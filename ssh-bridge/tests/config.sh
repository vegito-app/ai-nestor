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
export NESTOR_SSH_BRIDGE_AUTHORIZED_KEYS="$checkout/authorized_keys"
export VEGITO_DNS_SERVER=
docker compose --env-file /dev/null -f "$checkout/docker-compose.yml" \
    -f "$root/ssh-bridge/docker-compose.override.yml" config --format json |
python3 -c '
import json,sys
model=json.load(sys.stdin); s=model["services"]["server"]
port,=s["ports"]
assert port["target"]==22 and port["published"]=="22022"
assert not s.get("devices") and not s.get("privileged") and not s.get("container_name")
assert s["environment"]=={"DOCKER_HOST":"unix:///var/run/docker.sock"}
m={x["target"]:x for x in s["volumes"]}
assert m["/var/run/docker.sock"]["source"]=="/run/user/1000/docker.sock"
assert m["/workspaces"]["source"]=="/workspaces"
assert m["/run/agent-keys"]["read_only"]
assert m["/run/agent-keys"]["source"].endswith("/authorized_keys")
assert not m["/var/run/docker.sock"]["bind"]["create_host_path"]
assert s["entrypoint"][1].endswith("/ssh-container-start.sh")
assert not s.get("command")
assert set(model["volumes"])=={"hostkeys"}
'
