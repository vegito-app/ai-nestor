#!/bin/bash
set -euo pipefail

[[ $EUID != 0 && ${HERMES_DESKTOP:-false} == true && -n ${DISPLAY:-} &&
   -n ${NESTOR_T3_PROFILES:-} ]] || exit 0
mode=${NESTOR_T3_AUTOSTART:-desktop}
[[ $mode == cli || $mode == desktop ]] || exit 0

# Never initialize a temporary profile if restoration was skipped or failed.
for name in .t3 .config/t3code-v2; do
    [[ -d "$HOME/$name" && "$HOME/$name" -ef "$NESTOR_T3_PROFILES/$name" ]] || exit 0
done

# Serialize concurrent hooks. Keep the lock in the shell while T3 runs.
exec 9>>"$NESTOR_T3_PROFILES/../t3-autostart.lock"
flock -n 9 || exit 0
# Desktop and its bundled server use different process names.
if pgrep -u "$EUID" -x 't3|t3code' >/dev/null; then
    exit 0
else
    [[ $? == 1 ]] || exit 1
fi

cli="$HOME/.t3/bin/t3"
export T3CODE_HOME="$HOME/.t3"
if [[ $mode == cli && -x "$cli" ]] && "$cli" serve --help >/dev/null 2>&1; then
    # serve prints pairing details. Keep them out of Xpra and container logs.
    export T3CODE_LAN=false T3CODE_TAILSCALE_SERVE=false
    "$cli" serve --host 127.0.0.1 --port 3773 --base-dir "$T3CODE_HOME" \
        </dev/null >/dev/null 2>&1 9>&- || echo "T3 CLI failed to start or stopped unexpectedly" >&2
elif command -v t3code >/dev/null; then
    t3code 9>&-
fi
