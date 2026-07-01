#!/bin/bash

set -euo pipefail

# if [ -e /dev/kvm ]; then
#   KVM_GID_EXPECTED=$(stat -c '%g' /dev/kvm)
#   if ! id -G | tr ' ' '\n' | grep -qx "$KVM_GID_EXPECTED"; then
#     echo "❌ ERROR: android user is not in /dev/kvm group ($KVM_GID_EXPECTED)"
#     exit 1
#   fi
# fi

# 📱 Launch nestor compose
if [ "${VEGITO_AI_NESTOR_CONTAINER_INSTALL:-true}" = "true" ]; then
    nestor-container-install.sh
fi

# 🚀 Setup background services

# 🐧 Setup Debian
debian-entrypoint.sh echo "✅ Debian setup complete."

# 🐳 Setup Docker-in-Docker (rootless)
debian-dockerd-entrypoint.sh echo "✅ Docker-in-Docker setup complete."

# 🖥️ Setup X Display
desktop-x-entrypoint.sh echo "✅ Desktop X setup complete."

# 🤖 Setup AI runtime
ai-entrypoint.sh echo "✅ AI runtime setup complete."

# Write container capabilities
nestor-container-capabilities-detect.sh

# 📊 Start logging
exec "$@"