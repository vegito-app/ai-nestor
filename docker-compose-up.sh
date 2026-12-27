#! /usr/bin/env bash

set -euo pipefail

# Use the same Compose files for launch and config preview.
# Keep the existing base-only launch: dev overrides may publish extra ports.
docker_compose=${NESTOR_DOCKER_COMPOSE:-docker compose -f ${NESTOR_DIR}/docker-compose.yml}
if [[ "${NESTOR_SSH_BRIDGE:-false}" == true && "$docker_compose" != *"ssh-bridge/docker-compose.host.yml"* ]]; then
    docker_compose+=" -f ${NESTOR_DIR}/ssh-bridge/docker-compose.host.yml"
fi
# Keep GPU selection identical for preview and startup.
gpu_mode=${NESTOR_GPU_MODE:-none}
case "$gpu_mode" in
    nvidia) gpu_override=docker-compose-nvidia.yml ;;
    cdi-dind) gpu_override=docker-compose-cdi.yml ;;
    none) gpu_override= ;;
    *) echo "Invalid NESTOR_GPU_MODE: $gpu_mode (nvidia, cdi-dind, none)" >&2; exit 2 ;;
esac
for candidate in docker-compose-nvidia.yml docker-compose-cdi.yml; do
    if [[ "$docker_compose" == *"$candidate"* && "$candidate" != "$gpu_override" ]]; then
        echo "Conflicting GPU override: $candidate (NESTOR_GPU_MODE=$gpu_mode)" >&2
        exit 2
    fi
done
if [[ -n "$gpu_override" && "$docker_compose" != *"$gpu_override"* ]]; then
    docker_compose+=" -f ${NESTOR_DIR}/$gpu_override"
fi
if [[ "${NESTOR_KVM:-false}" == true ]]; then
    if [[ -z "${NESTOR_KVM_GID:-}" && -c /dev/kvm ]]; then
        NESTOR_KVM_GID=$(stat -c %g /dev/kvm)
    fi
    [[ "${NESTOR_KVM_GID:-}" =~ ^[0-9]+$ ]] || {
        echo "Set NESTOR_KVM_GID to the KVM device group on the Docker host" >&2
        exit 2
    }
    export NESTOR_KVM_GID
    docker_compose+=" -f ${NESTOR_DIR}/docker-compose-kvm.yml"
fi
if [[ "${1:-}" == --config ]]; then
    shift
    exec ${docker_compose} config "$@"
fi

CONTAINER_NAME=nestor
startup_timeout=${NESTOR_STARTUP_TIMEOUT:-900}
[[ "$startup_timeout" =~ ^[1-9][0-9]*$ ]] || { echo "Invalid NESTOR_STARTUP_TIMEOUT" >&2; exit 2; }
read -ra PORTS <<< "${NESTOR_PORTS_TO_WAIT_FOR:-2375 5901 8787}"

# Provision only when explicitly using CDI on the Docker host. A remote
# daemon must be provisioned independently; never modify the client machine.
if [[ "$gpu_mode" == cdi-dind ]]; then
    case "${NESTOR_CDI_PROVISION:-true}" in
        true)
            if [[ "$docker_compose" != "docker compose"* ]]; then
                echo "Automatic CDI provisioning requires local docker compose" >&2
                exit 2
            fi
            case " $docker_compose " in
                *" --context"*|*" --host"*|*" -H"*)
                    echo "Explicit Docker endpoint: provision CDI on the daemon host; set NESTOR_CDI_PROVISION=false" >&2
                    exit 2 ;;
            esac
            bash "${NESTOR_DIR}/hardware/nvidia-cdi-install.sh"
            ;;
        false) echo "Using pre-provisioned CDI on Docker daemon host" ;;
        *) echo "Invalid NESTOR_CDI_PROVISION (true/false)" >&2; exit 2 ;;
    esac
fi

# Recreate only after provisioning succeeds; no Make prerequisite removes the old container.
# Detached up must finish successfully before any readiness polling.
# In particular, a port collision must return Compose's failure immediately.
echo "📱 Launching nestor compose..."
if ${docker_compose} up -d --force-recreate "$CONTAINER_NAME"; then
    :
else
    rc=$?
    echo "❌ Compose failed to start $CONTAINER_NAME (exit $rc)" >&2
    exit "$rc"
fi

# Show startup logs without keeping an attached 'compose up' process alive.
${docker_compose} logs --follow --tail 100 "$CONTAINER_NAME" &
logs_pid=$!
cleanup() {
    kill "$logs_pid" 2>/dev/null || true
    wait "$logs_pid" 2>/dev/null || true
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

ready() {
    local port
    for port in "${PORTS[@]}"; do
        ${docker_compose} exec -T "$CONTAINER_NAME" nc -z -w 2 "$CONTAINER_NAME" "$port" >/dev/null 2>&1 || return 1
    done
    # A marker by itself does not prove that the Webapp is still serving.
    ${docker_compose} exec -T "$CONTAINER_NAME" /usr/local/bin/nestor-container-healthcheck.sh
}

deadline=$((SECONDS + startup_timeout))
while :; do
    running=$(${docker_compose} ps --status running -q "$CONTAINER_NAME")
    if [[ -z "$running" ]]; then
        echo "❌ $CONTAINER_NAME is no longer running" >&2
        exit 1
    fi
    if ready; then
        echo "✅ $CONTAINER_NAME is healthy"
        exit 0
    fi
    if (( SECONDS >= deadline )); then
        echo "❌ Timeout waiting for $CONTAINER_NAME readiness after ${startup_timeout}s" >&2
        exit 1
    fi
    echo "⏳ Waiting for $CONTAINER_NAME readiness..."
    sleep 1
done
