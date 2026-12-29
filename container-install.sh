#!/bin/bash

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

container_data=${CONTAINER_DATA:-${PWD}/.containers/nestor}
mkdir -p "$container_data"

desktop_state="$container_data/desktop"
if [[ "${NESTOR_DESKTOP_STATE:-auto}" == true ||
      ( "${NESTOR_DESKTOP_STATE:-auto}" == auto && -d "$desktop_state" ) ]]; then
    bash "${NESTOR_DIR:-$PWD}/desktop/install.sh" "$desktop_state" ||
        echo "Desktop setup incomplete. Check the Nestor startup log before opening the apps." >&2
fi

NESTOR_LOGS_DIR=${NESTOR_LOGS_DIR:-${container_data}}/logs
mkdir -p ${NESTOR_LOGS_DIR}

export NESTOR_LOGS_PATH=${NESTOR_LOGS_DIR}/nestor.log

mkdir -p "${container_data}/hermes-webui"

# Python / pip cache persistence
PIP_CACHE_DIR="${HOME}/.cache/pip"
PIP_PERSISTENT_DIR="${container_data}/pip"

mkdir -p "${HOME}/.cache" "${PIP_PERSISTENT_DIR}"

PIP_PERSISTENT_DIR="$(realpath "${PIP_PERSISTENT_DIR}")"

if [[ -L "${PIP_CACHE_DIR}" ]]; then

    if [[ "$(readlink -f "${PIP_CACHE_DIR}")" != \
          "${PIP_PERSISTENT_DIR}" ]]; then

        echo "Unexpected pip cache symbolic link." >&2
        exit 1

    fi

elif [[ -d "${PIP_CACHE_DIR}" ]]; then

    backup_dir="$(mktemp -d "${HOME}/.cache/pip-backup.XXXXXXXX")"

    mv -T "${PIP_CACHE_DIR}" "${backup_dir}/pip"

elif [[ -e "${PIP_CACHE_DIR}" ]]; then

    echo "Unexpected pip cache path." >&2
    exit 1

fi

ln -sfnT "${PIP_PERSISTENT_DIR}" "${PIP_CACHE_DIR}"

echo "📦 pip cache persistence enabled"

# GIT_TERMINAL_PROMPT=0 empêche les demandes interactives de credentials Git, 
# mais ne suffit pas à lui seul à empêcher les interactions SSH.
export GIT_TERMINAL_PROMPT=0

# Avec BatchMode=yes, le démarrage échouera explicitement si la clé n'est pas autorisée 
# ou si une authentification interactive e@st nécessaire.
# Il faudra enregistrer préalablement la clé d'hôte GitHub vérifiée dans known_hosts.
export GIT_SSH_COMMAND="${GIT_SSH_COMMAND:-ssh -o BatchMode=yes -o StrictHostKeyChecking=yes}"

# Hermes WebUI
hermes_webui_worktree="${HERMES_WEBUI_WORKTREE:-${PWD}/.hermes-webui}"
hermes_webui_repo="${HERMES_WEBUI_REPO:-https://github.com/nesquena/hermes-webui.git}"
hermes_webui_commit="${HERMES_WEBUI_COMMIT:-}"

echo "📦 Installing Hermes WebUI"

mkdir -p "$(dirname "${hermes_webui_worktree}")"

# Never delete an existing worktree automatically.
if [[ ! -e "${hermes_webui_worktree}/.git" ]]; then

    if [[ -e "${hermes_webui_worktree}" ]]; then
        echo "Existing Hermes WebUI directory is not a Git checkout." >&2
        exit 1
    fi

    echo "⬇️ Cloning Hermes WebUI..."

    GIT_TERMINAL_PROMPT=0 \
        git clone \
        "${hermes_webui_repo}" \
        "${hermes_webui_worktree}"

fi

if [[ -n "${hermes_webui_commit}" ]]; then

    echo "📌 Checkout Hermes WebUI ${hermes_webui_commit}"

    GIT_TERMINAL_PROMPT=0 \
        git -C "${hermes_webui_worktree}" fetch \
        --tags \
        "${hermes_webui_repo}" \
        "${hermes_webui_commit}"

    git -C "${hermes_webui_worktree}" checkout \
        --detach FETCH_HEAD

else

    echo "📌 No HERMES_WEBUI_COMMIT specified, keeping current checkout"

fi

echo "📌 Hermes WebUI revision: $(
    git -C "${hermes_webui_worktree}" rev-parse HEAD
)"

echo "📦 Hermes WebUI installation done"

# Bashrc enhancements for better usability
mkdir -p ~/.bashrc.d

nestor_home=${NESTOR_DIR:-${PWD}}

# Keep an existing legacy key store only when the canonical file is absent.
bridge_cache="$nestor_home/.containers/project"
if [[ ! -e "$bridge_cache/ssh/authorized_keys" && ! -L "$bridge_cache/ssh/authorized_keys" &&
      -s "$container_data/project/ssh/authorized_keys" ]]; then
    bridge_cache="$container_data/project"
fi
if [[ "${NESTOR_SSH_BRIDGE:-false}" == true ]]; then
    NESTOR_SSH_BRIDGE_CACHE="$bridge_cache" bash "$nestor_home/ssh-bridge/ssh-container-up.sh" install ||
        echo "SSH Bridge dependency installation failed; continuing without it" >&2
fi

cat <<EOF > ~/.bashrc.d/90-nestor.sh
# Environment variables
export NESTOR_HOME=$(printf %q "$nestor_home")
export NESTOR_SSH_BRIDGE_CACHE=$(printf %q "$bridge_cache")
export NESTOR_LOGS=${NESTOR_LOGS_PATH}
export HERMES_WEBUI_WORKTREE=${hermes_webui_worktree}
export HERMES_HOME="$(realpath "$HOME/.hermes")"

# Developer-friendly aliases
alias py='python3'

alias nestor-logs='tail -f ${NESTOR_LOGS_PATH}'
alias nestor-capabilities='cat /tmp/nestor-capabilities.json'

EOF

echo "Installed VEGITO AI NESTOR environment variables"
container_nestor_install=true
