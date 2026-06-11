#!/bin/bash


set -euo pipefail

# Dependency check for jq
if ! command -v jq >/dev/null 2>&1; then
    echo "❌ jq is required for capability detection"
    exit 1
fi

# Write capabilities JSON to /tmp/nestor-capabilities.json

mkdir -p /tmp

has_cmd() {
    command -v "$1" >/dev/null 2>&1 && echo true || echo false
}

# Helper to get version of a command in JSON-compatible format
get_version() {
    local cmd="$1"

    if ! command -v "$cmd" >/dev/null 2>&1; then
        echo "null"
        return
    fi

    case "$cmd" in
        docker)
            docker --version 2>/dev/null | sed -E 's/.*version ([^,]+).*/\1/' | head -1 | jq -R .
            ;;
        terraform)
            terraform version -json 2>/dev/null | jq -r '.terraform_version' | jq -R .
            ;;
        gcloud)
            gcloud version 2>/dev/null | head -1 | awk '{print $4}' | jq -R .
            ;;
        code)
            code --version 2>/dev/null | head -1 | jq -R .
            ;;
        obs)
            obs --version 2>/dev/null | head -1 | jq -R .
            ;;
        *)
            echo "null"
            ;;
    esac
}

gpu=false
if command -v nvidia-smi >/dev/null 2>&1; then
    if nvidia-smi >/dev/null 2>&1; then
        gpu=true
    fi
fi

GPU_NAME=null
GPU_MEMORY_MB=null

if [ "$gpu" = true ]; then
    GPU_NAME=$(nvidia-smi --query-gpu=name --format=csv,noheader | head -1 | jq -R .)
    GPU_MEMORY_MB=$(nvidia-smi --query-gpu=memory.total --format=csv,noheader,nounits | head -1)
fi

cat > /tmp/nestor-capabilities.json <<EOF
{
  "docker": {
    "enabled": $(has_cmd docker),
    "version": $(get_version docker)
  },
  "terraform": {
    "enabled": $(has_cmd terraform),
    "version": $(get_version terraform)
  },
  "gcloud": {
    "enabled": $(has_cmd gcloud),
    "version": $(get_version gcloud)
  },
  "vscode": {
    "enabled": $(has_cmd code),
    "version": $(get_version code)
  },
  "obs": {
    "enabled": $(has_cmd obs),
    "version": $(get_version obs)
  },
  "gpu": {
    "enabled": ${gpu},
    "name": ${GPU_NAME},
    "memory_mb": ${GPU_MEMORY_MB}
  }
}
EOF

echo "📦 Nestor capabilities:"
cat /tmp/nestor-capabilities.json
