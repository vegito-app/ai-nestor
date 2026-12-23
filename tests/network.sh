#!/usr/bin/env bash
# Run from the repository root. Real Compose rendering, simulated network calls.
set -euo pipefail
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cp docker-compose.yml nestor.mk "$tmp/"
cd "$tmp"
export REAL_DOCKER=$(command -v docker)
export PATH="$PWD:$PATH" VERSION=test ENV_FILE=.env HERMES_MATTERMOST_ADMIN_USER_ID=test
unset NESTOR_NETWORK NESTOR_NETWORK_NAME COMPOSE_FILE
cat > docker <<'EOF'
#!/bin/sh
if [ "$1" = compose ]; then exec "$REAL_DOCKER" "$@"; fi
[ "$1" = network ] || exit 2
echo "$2 $3" >> calls
[ "$2" = create ]
EOF
chmod +x docker
check_network() {
    local expected=$1
    : > calls
    make -f nestor.mk nestor-ai-network-ensure
    diff -u <(printf 'inspect %s\ncreate %s\n' "$expected" "$expected") calls
    docker compose -f docker-compose.yml config --format json |
        jq -e --arg name "$expected" '
          .networks["ai-nestor"].external and
          .networks["ai-nestor"].name == $name and
          (.services.nestor.networks["ai-nestor"].aliases | index("ai-nestor") != null)
        ' >/dev/null
}
touch .env
check_network ai-nestor
NESTOR_NETWORK_NAME=avalanche check_network avalanche
NESTOR_NETWORK=legacy check_network legacy
NESTOR_NETWORK_NAME=case NESTOR_NETWORK=old check_network case
echo NESTOR_NETWORK_NAME=corleone > .env
check_network corleone
