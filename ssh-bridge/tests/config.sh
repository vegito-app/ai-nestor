#!/usr/bin/env bash
# Usage: bash ssh-bridge/tests/config.sh /path/to/clean/docker-over-ssh-bridge
set -euo pipefail
root=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd -P)
checkout=$(cd "${1:?Supply bridge checkout}" && pwd -P)
bash -n "$root/ssh-bridge/ssh-container-start.sh"
bash -n "$root/ssh-bridge/ssh-container-up.sh"
bash -n "$root/container-agent-start.sh"
bash -n "$root/container-install.sh"
if DOCKER_HOST=unix:///var/run/docker.sock bash "$root/ssh-bridge/ssh-container-up.sh" check 2>/dev/null; then
    echo "Unexpected acceptance of outer daemon" >&2
    exit 1
fi
export NESTOR_SSH_BRIDGE_SOCKET=/run/user/1000/docker.sock
export NESTOR_SSH_BRIDGE_SCRIPTS="$root/ssh-bridge"
# Install in an isolated fixture: shared checkout keys must remain untouched.
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
# Verify the actual launcher, not merely the Make preview.
mkdir -p "$tmp/launch-bin"
cat > "$tmp/launch-bin/docker" <<'EOF'
#!/bin/sh
printf '%s\n' "$@"
EOF
chmod +x "$tmp/launch-bin/docker"
launch_config() {
    env -u NESTOR_DOCKER_COMPOSE NESTOR_DIR="$root" NESTOR_SSH_BRIDGE="$1" \
        PATH="$tmp/launch-bin:$PATH" bash "$root/docker-compose-up.sh" --config
}
disabled=$(launch_config false)
enabled=$(launch_config true)
grep -Fx "$root/docker-compose.yml" <<<"$disabled"
if grep -Fq 'ssh-bridge/docker-compose.host.yml' <<<"$disabled"; then
    echo "Disabled bridge included in actual startup" >&2
    exit 1
fi
grep -Fx "$root/ssh-bridge/docker-compose.host.yml" <<<"$enabled"
if grep -Fq 'docker-compose-dev.yml' <<<"$enabled"; then
    echo "Unexpected exposure of dev-only ports in startup" >&2
    exit 1
fi
# Check the actual outer port model without opening sockets or starting services.
for mode in false true; do
    env -u NESTOR_DOCKER_COMPOSE NESTOR_DIR="$root" NESTOR_GPU_MODE=none \
        NESTOR_SSH_BRIDGE="$mode" NESTOR_SSH_BRIDGE_BIND=127.0.0.1 \
        NESTOR_SSH_BRIDGE_HOST_PORT=22023 NESTOR_SSH_BRIDGE_PORT=22024 \
        VERSION=test ENV_FILE=/dev/null bash "$root/docker-compose-up.sh" --config --format json |
    python3 -c '
import json, sys
service = json.load(sys.stdin)["services"]["nestor"]
assert service["environment"]["NESTOR_SSH_BRIDGE"] == sys.argv[1]
assert all(p["target"] != 2222 for p in service["ports"])
ports = [p for p in service["ports"] if p["target"] in (22022, 22024) or p["published"] == "22023"]
if sys.argv[1] == "true":
    port, = ports
    assert (port["host_ip"], port["published"], port["target"]) == ("127.0.0.1", "22023", 22024)
else:
    assert not ports
' "$mode"
done
mkdir -p "$tmp/checkout/.git"
printf 'native bridge fixture\n' > "$tmp/checkout/authorized_keys"
mkdir -p "$tmp/bin"
cat > "$tmp/bin/git" <<'EOF'
#!/bin/sh
echo fixture-commit
EOF
chmod +x "$tmp/bin/git"
export NESTOR_SSH_BRIDGE_CACHE="$tmp/nestor"
export NESTOR_SSH_BRIDGE_WORKTREE="$tmp/checkout"
PATH="$tmp/bin:$PATH" bash "$root/ssh-bridge/ssh-container-up.sh" install
export NESTOR_SSH_BRIDGE_AUTHORIZED_KEYS="$NESTOR_SSH_BRIDGE_CACHE/ssh/authorized_keys"
test -f "$NESTOR_SSH_BRIDGE_AUTHORIZED_KEYS"
test ! -s "$NESTOR_SSH_BRIDGE_AUTHORIZED_KEYS"
printf 'nestor-only fixture\n' > "$NESTOR_SSH_BRIDGE_AUTHORIZED_KEYS"
PATH="$tmp/bin:$PATH" bash "$root/ssh-bridge/ssh-container-up.sh" install
test "$(cat "$NESTOR_SSH_BRIDGE_AUTHORIZED_KEYS")" = 'nestor-only fixture'
test "$(cat "$tmp/checkout/authorized_keys")" = 'native bridge fixture'
rm "$NESTOR_SSH_BRIDGE_AUTHORIZED_KEYS"
ln -s "$tmp/checkout/authorized_keys" "$NESTOR_SSH_BRIDGE_AUTHORIZED_KEYS"
if PATH="$tmp/bin:$PATH" bash "$root/ssh-bridge/ssh-container-up.sh" install; then
    echo "Unexpected acceptance of a symlink to the native keys" >&2
    exit 1
fi
rm "$NESTOR_SSH_BRIDGE_AUTHORIZED_KEYS"
printf 'nestor-only fixture\n' > "$NESTOR_SSH_BRIDGE_AUTHORIZED_KEYS"
export VEGITO_DNS_SERVER=
# An upstream Compose project can supply both a command and an env_file.
printf 'UPSTREAM_ONLY=fixture\n' > "$tmp/checkout/fixture.env"
cat > "$tmp/checkout/docker-compose.yml" <<'EOF'
services:
  server:
    image: fixture
    command: ["unexpected"]
    env_file: [fixture.env]
    environment:
      OTHER: fixture
EOF
for checkout in "$checkout" "$tmp/checkout"; do
docker compose --env-file /dev/null -f "$checkout/docker-compose.yml" \
    -f "$root/ssh-bridge/docker-compose.override.yml" config --format json |
python3 -c '
import json,os,sys
model=json.load(sys.stdin); s=model["services"]["server"]
port,=s["ports"]
assert port["target"]==22 and port["published"]=="22022"
assert not s.get("devices") and not s.get("privileged") and not s.get("container_name")
assert s["environment"]=={"DOCKER_HOST":"unix:///var/run/docker.sock"}
m={x["target"]:x for x in s["volumes"]}
assert m["/var/run/docker.sock"]["source"]=="/run/user/1000/docker.sock"
assert m["/workspaces"]["source"]=="/workspaces"
assert m["/run/agent-keys"]["read_only"]
assert m["/run/agent-keys"]["source"]==os.environ["NESTOR_SSH_BRIDGE_AUTHORIZED_KEYS"]
# Compose v2.34 omits false values in the normalized JSON.
for target in ("/var/run/docker.sock", "/run/agent-keys"):
    assert m[target]["type"] == "bind"
    assert m[target].get("bind", {}).get("create_host_path", False) is False
assert s["entrypoint"][1].endswith("/ssh-container-start.sh")
assert not s.get("command")
assert set(model["volumes"])=={"hostkeys"}
'
done
