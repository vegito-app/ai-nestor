#!/usr/bin/env bash
# AI Nestor v0.0.3 — full runtime or isolated WebUI diagnostics.
set -euo pipefail

mode=${1:-full}
case "$mode" in
    full|--webui-only) ;;
    *) echo "Usage: $0 [--webui-only]" >&2; exit 2 ;;
esac
if [[ -f "$HOME/.bashrc.d/90-nestor.sh" ]]; then
    source "$HOME/.bashrc.d/90-nestor.sh"
fi

ready=/tmp/.nestor-agent-ready
host=${NESTOR_INTERNAL_HOST:-ai-nestor}
web_host=${HERMES_WEBUI_HOST:-$host}
web_port=${HERMES_WEBUI_PORT:-8787}
web_proxy=8888
web_header=${NESTOR_WEBUI_PROXY_HOST:-hermes.vegito.lab}
worktree=${HERMES_WEBUI_WORKTREE:-$PWD/.hermes-webui}
agent_dir=${HERMES_WEBUI_AGENT_DIR:-$HOME/hermes}
python=${HERMES_WEBUI_PYTHON:-$agent_dir/.venv/bin/python}
pids=()
declare -A names=()
ssh_bridge_started=false
ssh_bridge_status=disabled
healthcheck=/usr/local/bin/nestor-container-healthcheck.sh
ssh_bridge_script="${NESTOR_HOME:-$PWD}/ssh-bridge/ssh-container-up.sh"

fail() { echo "ERROR: $*" >&2; exit 1; }
track() {
    pids+=("$1")
    names[$1]=$2
    printf 'Starting %s (pid %s)\n' "$2" "$1"
}
cleanup() {
    local rc=$? pid
    trap - EXIT
    trap '' INT TERM
    set +e
    if [[ "$mode" == full ]]; then rm -f "$ready"; fi
    if [[ "$ssh_bridge_started" == true ]]; then bash "$ssh_bridge_script" down; fi
    for pid in "${pids[@]}"; do kill -TERM "$pid" 2>/dev/null; done
    for pid in "${pids[@]}"; do wait "$pid" 2>/dev/null; done
    if [[ "$mode" == full ]]; then rm -f "$ready"; fi
    exit "$rc"
}
check_children() {
    local pid rc
    for pid in "${pids[@]}"; do
        if ! kill -0 "$pid" 2>/dev/null; then
            rc=0
            wait "$pid" || rc=$?
            fail "${names[$pid]} stopped (exit $rc)"
        fi
    done
}
await_service() {
    local name=$1 seconds=$2
    shift 2
    [[ "$seconds" =~ ^[1-9][0-9]*$ ]] || fail "Invalid timeout for $name"
    local deadline=$((SECONDS + seconds))
    until "$@"; do
        check_children
        (( SECONDS < deadline )) || fail "Timeout waiting for $name after ${seconds}s"
        sleep 1
    done
    check_children
    echo "Ready: $name"
}
tcp() { nc -z -w 2 "$1" "$2" >/dev/null 2>&1; }
http_probe() {
    local code
    code=$(curl --noproxy '*' -s --connect-timeout 2 --max-time 4 \
        -o /dev/null -w '%{http_code}' -H "Host: $web_header" "http://$1:$2/") || return 1
    [[ "$code" =~ ^[23][0-9][0-9]$ ]] || return 1
    echo "HTTP $code on $1:$2"
}
proxy() {
    local label=$1
    TARGET_HOST="$2" TARGET_PORT="$3" LISTEN_HOST="$4" LISTEN_PORT="$5" localproxy &
    track "$!" "$label"
}
[[ -x "$python" ]] || fail "Missing interpreter: $python"
[[ -f "$worktree/bootstrap.py" ]] || fail "Missing $worktree/bootstrap.py"
command -v localproxy >/dev/null || fail "Missing localproxy"
getent hosts "$web_host" >/dev/null || fail "Cannot resolve $web_host (use compose run --use-aliases)"
if tcp "$web_host" "$web_port" || tcp "$host" "$web_proxy"; then
    fail "WebUI or proxy already running. Use a fresh container."
fi
trap cleanup EXIT
trap 'exit 143' TERM
trap 'exit 130' INT

if [[ "$mode" == full ]]; then
    rm -f "$ready"
    if [[ "${HERMES_DESKTOP:-false}" == true ]]; then
        rm -f /tmp/.xdisplay-ready
        (
            # Xpra runs --start once per server with the session display and D-Bus.
            if [[ ${DISPLAY_MODE:-xpra} == xpra && ${NESTOR_T3_AUTOSTART:-desktop} != false &&
                  ${NESTOR_DESKTOP_STATE:-auto} != false ]]; then
                export NESTOR_T3_PROFILES="${CONTAINER_DATA:-$PWD/.containers/nestor}/desktop/profiles"
                export XPRA_ARGS="${XPRA_ARGS:+$XPRA_ARGS }--start=/usr/local/bin/nestor-t3-autostart"
            fi
            exec desktop-x-start.sh
        ) &
        track "$!" Desktop-X
        await_service Desktop-X 120 test -f /tmp/.xdisplay-ready
    fi
    rm -f /tmp/.dockerd-ready
    debian-dind-start.sh &
    track "$!" dockerd
    await_service dockerd 150 test -f /tmp/.dockerd-ready

    if [[ "${NESTOR_SSH_BRIDGE:-false}" == true ]]; then
        if bash "$ssh_bridge_script" up; then
            ssh_bridge_started=true
            ssh_bridge_status=ready
        else
            ssh_bridge_status=failed
            echo "SSH Bridge did not start; continuing Nestor without SSH access" >&2
            bash "$ssh_bridge_script" down || true
        fi
    else
        echo "SSH Bridge disabled (NESTOR_SSH_BRIDGE is not true)"
    fi

    # Optional legacy socket bridge, local to this container.
    if [[ "${NESTOR_DOCKER_BRIDGE:-false}" == true ]]; then
        socat TCP-LISTEN:2376,bind=127.0.0.1,reuseaddr,fork "UNIX-CONNECT:/run/user/$(id -u)/docker.sock" &
        track "$!" docker-bridge
    fi
    ollama_port=${OLLAMA_PORT:-11434}
    ollama_addr=${OLLAMA_LISTEN_ADDR:-${OLLAMA_HOST_IP:-127.0.0.1}:$ollama_port}
    export OLLAMA_LISTEN_ADDR="$ollama_addr"
    ai-runtime-start.sh &
    track "$!" ai-runtime
    await_service Ollama "${OLLAMA_STARTUP_TIMEOUT:-120}" curl --noproxy '*' -fs \
        --connect-timeout 2 --max-time 4 -o /dev/null "http://$ollama_addr/api/version"
    proxy ollama-proxy "${ollama_addr%:*}" "${ollama_addr##*:}" "${OLLAMA_LAN_DOMAIN:-ollama.vegito.lab}" 12434
    ai-nestor serve &
    track "$!" ai-nestor
    await_service Nestor 60 tcp "$host" "${PORT:-9090}"
fi

# Keep Hermes-specific Python settings out of Desktop-X and system utilities.
(
    export HERMES_WEBUI_AGENT_DIR="$agent_dir" HERMES_WEBUI_PYTHON="$python"
    export HERMES_WEBUI_DISABLE_LOCAL_VENV=true
    export PYTHONPATH="$agent_dir${PYTHONPATH:+:$PYTHONPATH}"
    cd "$worktree"
    exec "$python" bootstrap.py --foreground --host "$web_host" "$web_port"
) &
track "$!" Hermes-WebUI
await_service Hermes-WebUI "${HERMES_WEBUI_STARTUP_TIMEOUT:-300}" http_probe "$web_host" "$web_port"
proxy webui-proxy "$web_host" "$web_port" "$web_header" "$web_proxy"
await_service webui-proxy 20 http_probe "$host" "$web_proxy"
if [[ "$mode" == full ]]; then
    webapp_port=${HERMES_WEBAPP_PORT:-${HERMES_DASHBOARD_PORT:-9119}}
    webapp_host=127.0.0.1

    echo "Preparing Hermes Gateway Webapp"

    hermes config set webapp.enabled true
    hermes config set webapp.host "$webapp_host"
    hermes config set webapp.port "$webapp_port"

    # Apply the explicitly selected auth plugin before the gateway starts.
    /usr/local/bin/nestor-webapp-auth.sh

    # Reuse the image renderer. Keep a fallback for older images and updates.
    webapp_dist=${HERMES_WEBAPP_DIST:-$agent_dir/apps/desktop/dist-webapp}
    if [[ "${NESTOR_WEBAPP_REBUILD:-false}" == true ||
          ! -s "$webapp_dist/index.html" || -e "$webapp_dist/.hermes-stale" ]]; then
        hermes webapp --build-only
    else
        echo "Using prebuilt Hermes Webapp: $webapp_dist"
    fi

    # The gateway is the long-running supervised process.
    hermes gateway run &
    track "$!" gateway

    await_service Hermes-Webapp \
        "${HERMES_WEBAPP_STARTUP_TIMEOUT:-120}" \
        "$healthcheck" --webapp "$webapp_host" "$webapp_port"

    # Preserve the existing network contract.
    proxy webapp-proxy \
        "$webapp_host" \
        "$webapp_port" \
        "${NESTOR_WEBAPP_PROXY_HOST:-hermes-dashboard.vegito.lab}" \
        9229

    await_service webapp-proxy 20 "$healthcheck" --webapp-all

    mark_ready() {
        printf '{"status":"ready","ts":%s,"capabilities":"/tmp/nestor-capabilities.json","ssh_bridge":"%s"}\n' \
            "$(date +%s)" "$ssh_bridge_status" > "$ready"
    }
    # Revoke the startup marker if the live Webapp or proxy goes away,
    # even if the gateway process itself continues running.
    watch_webapp() {
        while sleep 5; do
            if "$healthcheck" --webapp-all; then
                if [[ ! -f "$ready" ]]; then
                    mark_ready
                    echo "Hermes Webapp readiness restored"
                fi
            elif [[ -f "$ready" ]]; then
                rm -f "$ready"
                echo "Hermes Webapp unavailable; Nestor is not ready" >&2
            fi
        done
    }
    mark_ready
    watch_webapp &
    track "$!" webapp-readiness
fi
echo "Nestor ($mode) supervising services. Ctrl+C to stop."
rc=0
wait -n -p stopped "${pids[@]}" || rc=$?
echo "Unexpected stop: ${names[${stopped:-0}]:-unknown} (exit $rc)" >&2
if (( rc == 0 )); then rc=1; fi
exit "$rc"
