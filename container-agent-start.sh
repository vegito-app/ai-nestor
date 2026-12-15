#!/bin/bash

set -euo pipefail

source ${HOME}/.bashrc.d/90-nestor.sh

# Nettoyage du flag d'état à chaque arrêt
rm -f /tmp/.nestor-agent-ready

bg_pids=()

kill_jobs() {
    echo "🧼 Cleaning up Nestor services..."
    for pid in "${bg_pids[@]}"; do
        kill "$pid" 2>/dev/null || true
        wait "$pid" 2>/dev/null || true
    done
}

trap kill_jobs EXIT

echo "🤖 Starting Nestor runtime..."

if [[ "${HERMES_DESKTOP:-false}" == "true" ]]; then
  if ! command -v desktop-x-start.sh >/dev/null 2>&1; then
    echo "❌ Desktop-X requested but not installed" >&2
    exit 1
  fi

  desktop-x-start.sh &
  bg_pids+=("$!")
  {
    until test -f /tmp/.xdisplay-ready; do
      echo "⏳ Waiting for desktop-x to start..."
      sleep 1
    done
    echo "✅ service xdisplay ready"
  }
else
  echo "⏭️ Desktop-X disabled"
fi


debian-dind-start.sh &
bg_pids+=("$!")

{
  until test -f /tmp/.dockerd-ready; do
    echo "⏳ Waiting for dockerd to start..."
    sleep 1
  done
  echo "✅ service dockerd ready"
} 

socat TCP-LISTEN:2376,fork UNIX-CONNECT:/run/user/1000/docker.sock &

ollama_host_ip=${OLLAMA_HOST_IP:-127.0.0.1}
ollama_port=${OLLAMA_PORT:-11434}
ollama_default_listen_addr=${ollama_host_ip}:${ollama_port}
ollama_listen_addr=${OLLAMA_LISTEN_ADDR:-${ollama_default_listen_addr}}

ollama_host_domain=${OLLAMA_LAN_DOMAIN:-ollama.vegito.lab}
container_hostname=ai-nestor

# Forward lo Docker host as localhost from this container
TARGET_HOST=${container_hostname} \
LISTEN_HOST=${ollama_host_domain} \
TARGET_PORT=${ollama_port} \
LISTEN_PORT=12434 \
localproxy &
bg_pids+=("$!")

# ⚡ Start AI runtime in background
ai-runtime-start.sh &
bg_pids+=("$!")

{
export HERMES_WEBUI_PYTHON="${HERMES_WEBUI_PYTHON:-${HOME}/hermes/.venv/bin/python}"

"${HERMES_WEBUI_PYTHON}" bootstrap.py &

hermes_webui_pid=$!
hermes_webui_timeout="${HERMES_WEBUI_STARTUP_TIMEOUT:-300}"

deadline=$((SECONDS + hermes_webui_timeout))

until nc -z "${hermes_webui_host}" "${hermes_webui_port}"; do

    if ! kill -0 "${hermes_webui_pid}" 2>/dev/null; then
        echo "❌ Hermes WebUI bootstrap exited unexpectedly" >&2

        exit_code=0
        wait "${hermes_webui_pid}" || exit_code=$?

        echo "Exit code: ${exit_code}" >&2
        exit 1
    fi

    if (( SECONDS >= deadline )); then
        echo "❌ Hermes WebUI startup timeout" >&2
        kill "${hermes_webui_pid}" 2>/dev/null || true
        exit 1
    fi

    echo "⏳ Waiting for Hermes WebUI to be ready..."
    sleep 1

done

echo "✅ Hermes WebUI is ready"
} 

until curl -s http://${ollama_listen_addr}; do
    echo "⏳ Waiting for AI Nestor to be ready..."
    sleep 1
done

ai_nestor_port=${PORT:-9090}

# 🚀 Start Nestor
ai-nestor serve &
nestor_pid="$!"

until nc -z ai-nestor ${ai_nestor_port}; do
    echo "⏳ Waiting for Nestor to be ready..."
    sleep 1
done

echo "✅ AI Nestor agent started successfully."

cd "${HERMES_WEBUI_WORKTREE:-${HOME}/hermes-webui}"

python3 bootstrap.py &
bg_pids+=("$!")

hermes_webui_port=${HERMES_WEBUI_PORT:-8787}
hermes_webui_host=${container_hostname}

until nc -z ${hermes_webui_host} ${hermes_webui_port}; do
    echo "⏳ Waiting for Hermes WebUI to be ready..."
    sleep 1
done

# Forward lo Docker host as localhost from this container
TARGET_HOST=${hermes_webui_host} \
TARGET_PORT=${hermes_webui_port} \
LISTEN_PORT=8888 \
LISTEN_HOST=hermes.vegito.lab \
localproxy &
bg_pids+=("$!")

echo "🚀 Starting Hermes Dashboard..."
hermes_dashboard_port=${HERMES_DASHBOARD_PORT:-9119} 
hermes dashboard \
  --host 127.0.0.1 \
  --port ${hermes_dashboard_port} \
  --no-open \
  --insecure &
bg_pids+=("$!")
      
until nc -z 127.0.0.1 ${hermes_dashboard_port} ; do \
  echo waiting Hermes Dashboard ; \
  sleep 1 ; \
done

# Forward lo Docker host as localhost from this container
TARGET_HOST=127.0.0.1 \
TARGET_PORT=${hermes_dashboard_port} \
LISTEN_PORT=9229 \
LISTEN_HOST=hermes-dashboard.vegito.lab \
localproxy &
bg_pids+=("$!")

echo "🚀 Starting Hermes Gateway..."

hermes gateway &
bg_pids+=("$!")

echo "✅ Hermes WebUI started successfully."

# Create a ready flag file for healthchecks and other services to know when the AI agent is ready
echo "{\"status\":\"ready\",\"ts\":$(date +%s),\"capabilities\":\"/tmp/nestor-capabilities.json\"}" > /tmp/.nestor-agent-ready

wait $nestor_pid