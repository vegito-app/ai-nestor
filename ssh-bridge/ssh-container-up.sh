#!/usr/bin/env bash
set -euo pipefail

scripts=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)
checkout="${NESTOR_SSH_BRIDGE_WORKTREE:-/workspaces/docker-ssh-bridge}"
fail() { echo "SSH Bridge: $*" >&2; exit 1; }

# Only instance-specific keys; never use the generic checkout's authorized_keys.
: "${NESTOR_SSH_BRIDGE_CACHE:?NESTOR_SSH_BRIDGE_CACHE must be set}"

[[ "$NESTOR_SSH_BRIDGE_CACHE" = /* ]] ||
    fail "NESTOR_SSH_BRIDGE_CACHE must be an absolute path"

keys_dir="${NESTOR_SSH_BRIDGE_CACHE%/}/ssh"

export NESTOR_SSH_BRIDGE_AUTHORIZED_KEYS="$keys_dir/authorized_keys"
validate_key_path() {
    [[ ! -L "$keys_dir" && ! -L "$NESTOR_SSH_BRIDGE_AUTHORIZED_KEYS" ]] ||
        fail "Refusing symbolic links for bridge authorization"
}

# Install needs Git only, before dockerd is ready.
if [[ "${1:-}" == install ]]; then
    repo=${NESTOR_SSH_BRIDGE_REPO:-https://github.com/vegito-app/docker-over-ssh-bridge.git}
    ref=${NESTOR_SSH_BRIDGE_REF:-8c802e7bcfac12c3dde5643a05ad4f7358127097}
    mkdir -p "$(dirname "$checkout")"
    if [[ ! -e "$checkout" ]]; then
        GIT_TERMINAL_PROMPT=0 git clone --no-checkout "$repo" "$checkout"
        GIT_TERMINAL_PROMPT=0 git -C "$checkout" fetch origin "$ref"
        git -C "$checkout" checkout --detach FETCH_HEAD
    else
        test -e "$checkout/.git" || fail "Not a Git checkout: $checkout"
        # Reuse the operator checkout without fetching, checking out or resetting it.
        echo "SSH Bridge: using existing checkout $(git -C "$checkout" rev-parse HEAD)"
    fi
    validate_key_path
    umask 077
    mkdir -p "$keys_dir"
    if [[ ! -e "$NESTOR_SSH_BRIDGE_AUTHORIZED_KEYS" ]]; then
        (set -o noclobber; : > "$NESTOR_SSH_BRIDGE_AUTHORIZED_KEYS")
    fi
    [[ -f "$NESTOR_SSH_BRIDGE_AUTHORIZED_KEYS" ]] || fail "Expected a regular authorized_keys file"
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
validate_key_path
export NESTOR_SSH_BRIDGE_IMAGE="${NESTOR_SSH_BRIDGE_IMAGE:-registry-public.vegito.app/vegito-app/vegito-docker-over-ssh-bridge:server-nodejs-v0.0.1}"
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
        test -s "$NESTOR_SSH_BRIDGE_AUTHORIZED_KEYS" && ssh-keygen -lf "$NESTOR_SSH_BRIDGE_AUTHORIZED_KEYS" >/dev/null ||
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
