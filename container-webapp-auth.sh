#!/usr/bin/env bash
# Bootstrap only an explicitly selected bundled Webapp auth provider.
set -euo pipefail

case "${NESTOR_HERMES_WEBAPP_AUTH_PROVIDER:-configured}" in
    configured)
        # Keep operator-provisioned password, OAuth/OIDC and token settings.
        ;;
    basic)
        echo "Preparing Hermes Webapp basic auth (private networks only)"
        if ! hermes -p default plugins enable basic; then
            echo "Hermes Webapp: basic provider activation failed; check the plugin installation." >&2
            echo "If the password is missing, provision it once as the Nestor user: hermes -p default webapp password" >&2
            exit 1
        fi
        ;;
    *)
        echo "Invalid NESTOR_HERMES_WEBAPP_AUTH_PROVIDER (configured or basic)" >&2
        exit 2
        ;;
esac
