#!/usr/bin/env bash
set -euo pipefail

scripts=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)
root=$(dirname "$scripts")
state="${NESTOR_CACHE:-${CONTAINER_DATA:-$root/.containers/nestor}}/ssh-bridge"
checkout="$state/docker-ssh-bridge"
fail() { echo "SSH Bridge: $*" >&2; exit 1; }

# Install needs Git only, before dockerd is ready.
if [[ "${1:-}" == install ]]; then
    repo=${NESTOR_SSH_BRIDGE_REPO:-https://github.com/vegito-app/docker-over-ssh-bridge.git}
    ref=${NESTOR_SSH_BRIDGE_REF:-8c802e7bcfac12c3dde5643a05ad4f7358127097}
    mkdir -p "$state"
    if [[ ! -e "$checkout" ]]; then
        GIT_TERMINAL_PROMPT=0 git clone --no-checkout "$repo" "$checkout"
        GIT_TERMINAL_PROMPT=0 git -C "$checkout" fetch origin "$ref"
        git -C "$checkout" checkout --detach FETCH_HEAD
    else
        test -e "$checkout/.git" || fail "Not a Git checkout: $checkout"
        # Preserve agent changes. Changing the ref is an explicit operator action.
        [[ "$(git -C "$checkout" rev-parse HEAD)" == "$ref" ]] ||
            fail "Checkout differs from pinned ref $ref; review it before upgrading"
    fi
    exit 0
fi

uid=$(id -u)
[[ "$uid" != 0 ]] || fail "Run as nestor"
export NESTOR_SSH_BRIDGE_SOCKET="/run/user/$uid/docker.sock"
endpoint="unix://$NESTOR_SSH_BRIDGE_SOCKET"
[[ "${DOCKER_HOST:-$endpoint}" == "$endpoint" ]] || fail "Unexpected DOCKER_HOST"
[[ -S "$NESTOR_SSH_BRIDGE_SOCKET" ]] || fail "Rootless socket unavailable"
unset DOCKER_CONTEXT DOCKER_TLS_VERIFY DOCKER_CERT_PATH
export DOCKER_HOST="$endpoint"
docker info --format '{{json .SecurityOptions}}' | grep -q 'name=rootless' || fail "Expected rootless daemon"

export NESTOR_SSH_BRIDGE_SCRIPTS="$scripts"
export NESTOR_SSH_BRIDGE_AUTHORIZED_KEYS="$state/authorized_keys"
export NESTOR_SSH_BRIDGE_IMAGE="${NESTOR_SSH_BRIDGE_IMAGE:-dbndev/ssh-bridge}"
export VEGITO_DNS_SERVER="${VEGITO_DNS_SERVER:-}"
compose() {
    docker compose --env-file /dev/null -p nestor-ssh-bridge \
        -f "$checkout/docker-compose.yml" -f "$scripts/docker-compose.override.yml" "$@"
}
case "${1:-up}" in
    check|up)
        docker run --rm --network none --entrypoint /bin/true "$NESTOR_SSH_BRIDGE_IMAGE" ||
            fail "OCI/image preflight failed before SSH (inspect the outer Nestor and kernel logs)"
        [[ "${1:-up}" == up ]] || exit 0
        test -f "$NESTOR_SSH_BRIDGE_AUTHORIZED_KEYS" && ssh-keygen -lf "$NESTOR_SSH_BRIDGE_AUTHORIZED_KEYS" >/dev/null ||
            fail "Provision the public key in $NESTOR_SSH_BRIDGE_AUTHORIZED_KEYS"
        compose up -d --wait --wait-timeout 75 server
        expected=$(docker info --format '{{.ID}}')
        actual=$(compose exec -T server docker info --format '{{.ID}}')
        [[ -n "$expected" && "$expected" == "$actual" ]] || fail "Daemon ID mismatch"
        compose exec -T server ssh-keygen -lf /var/lib/bridge-keys/ssh_host_ed25519_key.pub
        ;;
    down) compose down ;;
    logs) compose logs server ;;
    *) fail "Usage: $0 install|check|up|down|logs" ;;
esac
