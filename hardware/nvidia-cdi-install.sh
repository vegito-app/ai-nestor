#!/usr/bin/env bash
# Run only on the Linux host of the native Docker daemon.
set -euo pipefail

fail() { echo "CDI: $*" >&2; exit 1; }
[[ "$(uname -s)" == Linux ]] || fail "provision on the Linux Docker host"
[[ ! -e /.dockerenv && ! -e /run/.containerenv ]] || fail "provision on the host, not inside a container"

# DOCKER_CONTEXT takes precedence over DOCKER_HOST when explicitly set.
if [[ -n "${DOCKER_CONTEXT:-}" || -z "${DOCKER_HOST:-}" ]]; then
    endpoint=$(docker context inspect --format '{{.Endpoints.docker.Host}}' "${DOCKER_CONTEXT:-$(docker context show)}")
else
    endpoint=$DOCKER_HOST
fi
case "$endpoint" in
    unix:///var/run/docker.sock|unix:///run/docker.sock) ;;
    *) fail "not the local native Docker socket ($endpoint); provision on the daemon host and set NESTOR_CDI_PROVISION=false" ;;
esac
security=$(docker info --format '{{json .SecurityOptions}}')
[[ "$security" != *rootless* ]] || fail "refusing to provision the inner rootless daemon"

device=vegito.app/gpu-dind=all
file=/var/run/cdi/vegito-gpu-dind.yaml
command -v nvidia-ctk >/dev/null || fail "install NVIDIA Container Toolkit on the host"
available() {
    nvidia-ctk cdi list | grep -Fx "$device" >/dev/null
}
if available; then
    echo "CDI: already available: $device"
    exit 0
fi

# Do not edit the NVIDIA global configuration or its standard CDI spec.
# Use the packaged binary for privileged generation, never a repository script.
args=(/usr/bin/nvidia-ctk cdi generate --vendor=vegito.app --class=gpu-dind
      --disable-hook=disable-device-node-modification "--output=$file")
manual() {
    echo "CDI: custom device missing; provision it manually on the Docker host:" >&2
    printf '  sudo' >&2
    printf ' %q' "${args[@]}" >&2
    printf '\n' >&2
    echo "CDI: then rerun the previous make command. Use NESTOR_GPU_MODE=none only if GPU injection is not required." >&2
}
echo "CDI: generating $file"
if [[ "$(id -u)" == 0 ]]; then
    "${args[@]}" || { manual; fail "generation failed"; }
else
    sudo -n "${args[@]}" || { manual; fail "generation failed; no container was recreated"; }
fi
available || { manual; fail "$device not registered after generation"; }
echo "CDI: ready: $device"
