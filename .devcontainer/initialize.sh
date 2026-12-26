#!/usr/bin/env bash
# Dev Containers initializeCommand executes on the workstation/daemon host,
# before creating the development container. Never provision CDI from DinD.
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
