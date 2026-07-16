#!/bin/sh

set -euo pipefail


container_nestor_install=false
# 🧹 Function called at the end of the script to check for success
check_success() {
    if [ $container_nestor_install = true ]; then
        echo "♻️ Nestor refreshed successfully."
    else
        echo "❌ Nestor refresh failed."
    fi
}

# 🚨 Register cleanup function to run on script exit
trap check_success EXIT

echo "🚀 Starting Nestor installation..."

# Local Container Cache
local_container_cache=${VEGITO_AI_NESTOR_CONTAINER_CACHE:-${LOCAL_DIR:-${PWD}}/.containers/nestor}
mkdir -p $local_container_cache

NESTOR_LOGS_DIR=${NESTOR_LOGS_DIR:-${local_container_cache}}/logs
mkdir -p ${NESTOR_LOGS_DIR}

export NESTOR_LOGS_PATH=${NESTOR_LOGS_DIR}/nestor.log

mkdir -p "${local_container_cache}/hermes-webui"

# Python/pip cache
# This allows you to persist your pip configuration across container rebuilds.
PIP_CACHE_DIR=${HOME}/.cache/pip
[ -d $PIP_CACHE_DIR ] && mv $PIP_CACHE_DIR ${PIP_CACHE_DIR}_back || true
mkdir -p ${local_container_cache}/pip ${PIP_CACHE_DIR}
ln -sf ${local_container_cache}/pip $PIP_CACHE_DIR


# Hermes WebUI
hermes_webui_worktree=${HERMES_WEBUI_WORKTREE:-${PWD}/.hermes-webui}
hermes_repo=${HERMES_WEBUI_REPO:-https://github.com/nesquena/hermes-webui.git}
hermes_commit=${HERMES_WEBUI_COMMIT:-}

echo "📦 Installing hermes-webui"

mkdir -p "$(dirname "${hermes_webui_worktree}")"

if [ ! -d "${hermes_webui_worktree}/.git" ]; then
    rm -rf "${hermes_webui_worktree}"
    echo "⬇️ Cloning Hermes WebUI..."
    git clone "${hermes_repo}" "${hermes_webui_worktree}"
fi

cd "${hermes_webui_worktree}"

if [ -n "${hermes_commit}" ]; then
    echo "📌 Checkout Hermes WebUI commit ${hermes_commit}"
    git fetch --all --tags --prune
    git checkout "${hermes_commit}"
else
    echo "📌 No HERMES_WEBUI_COMMIT specified, keeping current checkout"
fi

echo "📦 Hermes webui installation done"

# Bashrc enhancements for better usability
mkdir -p ~/.bashrc.d

nestor_home=${VEGITO_AI_NESTOR_DIR:-${PWD}}

cat <<EOF > ~/.bashrc.d/90-nestor.sh
# Environment variables
export NESTOR_HOME=${nestor_home}
export NESTOR_CACHE=${local_container_cache}
export NESTOR_LOGS=${NESTOR_LOGS_PATH}
export HERMES_WEBUI_WORKTREE=${hermes_webui_worktree}

# Developer-friendly aliases
alias py='python3'

alias nestor-logs='tail -f ${NESTOR_LOGS_PATH}'
alias nestor-capabilities='cat /tmp/nestor-capabilities.json'

EOF

echo "Installed VEGITO AI NESTOR environment variables"
container_nestor_install=true
