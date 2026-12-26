#!/usr/bin/env bash
# Dev Containers initializeCommand runs on the machine hosting the VS Code
# Dev Containers CLI. This can be a container (e.g. docker-over-ssh-bridge),
# even when the Docker daemon itself runs on another Linux host.
set -euo pipefail

repo_root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)
gpu_mode=${NESTOR_GPU_MODE:-nvidia}

case "$gpu_mode" in
    cdi-dind)
        echo "Devcontainer: provisioning CDI on the Docker daemon host"
        bash "$repo_root/hardware/nvidia-cdi-install.sh"
        ;;
    nvidia|none)
        echo "Devcontainer: CDI provisioning not required (NESTOR_GPU_MODE=$gpu_mode)"
        ;;
    *)
        echo "Invalid NESTOR_GPU_MODE: $gpu_mode (nvidia, cdi-dind, none)" >&2
        exit 2
        ;;
esac
