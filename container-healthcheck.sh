#!/bin/sh
set -eu

webapp_probe() {
    host=$1
    port=$2
    header=${3:-}
    if [ -n "$header" ]; then
        set -- -H "Host: $header"
    else
        set --
    fi
    # Public Hermes status endpoint: no credentials needed. Do not follow
    # redirects or accept an arbitrary listener on the configured TCP port.
    body=$(curl --noproxy '*' -fsS --connect-timeout 2 --max-time 4         "$@" "http://$host:$port/api/status" 2>/dev/null) || return 1
    printf '%s' "$body" | python3 -c '
import json, sys
try:
    status = json.load(sys.stdin)
    required = status["auth_required"]
    providers = status["auth_providers"]
    valid = type(required) is bool and isinstance(providers, list)
    if required:
        valid = valid and bool(providers)
except (ValueError, KeyError, TypeError):
    valid = False
sys.exit(0 if valid else 1)
'
}
webapp_all() {
    webapp_probe 127.0.0.1 "${HERMES_WEBAPP_PORT:-${HERMES_DASHBOARD_PORT:-9119}}" &&
        webapp_probe "${NESTOR_INTERNAL_HOST:-ai-nestor}" 9229 "${NESTOR_WEBAPP_PROXY_HOST:-hermes-dashboard.vegito.lab}"
}

case "${1:-}" in
    --webapp) shift; webapp_probe "$@"; exit $? ;;
    --webapp-all) webapp_all; exit $? ;;
    "") ;;
    *) exit 2 ;;
esac

test -f /tmp/.dockerd-ready
if [ "${HERMES_DESKTOP:-false}" = true ]; then
    test -f /tmp/.xdisplay-ready
fi
test -f /tmp/.nestor-agent-ready
webapp_all
