#!/bin/bash

set -euo pipefail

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

desktop-x-start.sh &
bg_pids+=("$!")

{
  until test -f /tmp/.xdisplay-ready; do
    echo "⏳ Waiting for desktop-x to start..."
    sleep 1
  done
  echo "✅ service xdisplay ready"
} 

debian-dind-start.sh &
bg_pids+=("$!")

{
  until test -f /tmp/.dockerd-ready; do
    echo "⏳ Waiting for dockerd to start..."
    sleep 1
  done
  echo "✅ service dockerd ready"
} 

OLLAMA_LISTEN_ADDR=${OLLAMA_LISTEN_ADDR:-127.0.0.1:11434}

# ⚡ Start AI runtime in background
ai-runtime-start.sh &
bg_pids+=("$!")

{
  until test -f /tmp/.ai-runtime-ready; do
    echo "⏳ Waiting for to Ai runtime start..."
    sleep 1
  done
  echo "✅ service dockerd ready"
} 

until curl -s http://$OLLAMA_LISTEN_ADDR; do
    echo "⏳ Waiting for AI Nestor to be ready..."
    sleep 1
done

PORT=${PORT:-9090}

# 🚀 Start Nestor
ai-nestor serve &
nestor_pid="$!"

until nc -z ai-nestor $PORT; do
    echo "⏳ Waiting for Nestor to be ready..."
    sleep 1
done

echo "✅ AI Nestor agent started successfully."

cd ${HERMES_WEBUI_DIR:-.} && python3 bootstrap.py &
bg_pids+=("$!")

{
  until test -f /tmp/.dockerd-ready; do
    echo "⏳ Waiting for dockerd to start..."
    sleep 1
  done
  echo "✅ service dockerd ready"
} 
socat TCP-LISTEN:2376,fork UNIX-CONNECT:/run/user/1000/docker.sock &
{
  until test -f /tmp/.xdisplay-ready; do
    echo "⏳ Waiting for desktop-x to start..."
    sleep 1
  done
  echo "✅ service xdisplay ready"
} 

# hermes dashboard \
#   --host 127.0.0.1 \
#   --port ${HERMES_DASHBOARD_PORT} \
#   --no-open \
#   --insecure &
# bg_pids+=("$!")
      
# until nc -z ${HERMES_WEBUI_HOST:-127.0.0.1} ${HERMES_WEBUI_PORT:-8787} || nc -z 127.0.0.1 8787; do
#     echo "⏳ Waiting for Hermes WebUI to be ready..."
#     sleep 1
# done

echo "✅ Hermes WebUI started successfully."

# Create a ready flag file for healthchecks and other services to know when the AI agent is ready
echo "{\"status\":\"ready\",\"ts\":$(date +%s),\"capabilities\":\"/tmp/nestor-capabilities.json\"}" > /tmp/.nestor-agent-ready

wait $nestor_pid