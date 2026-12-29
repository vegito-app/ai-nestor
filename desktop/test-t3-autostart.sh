#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
unset NESTOR_T3_AUTOSTART
export HOME="$tmp/home" DISPLAY=:99 HERMES_DESKTOP=true
export NESTOR_T3_PROFILES="$tmp/state/profiles"
mkdir -p "$tmp/bin" "$HOME"
NESTOR_DESKTOP_PACKAGES=false bash desktop/install.sh "$tmp/state"

# Never resolve the real desktop binary, even in the missing-package case.
run_hook() { PATH="$tmp/bin" /bin/bash desktop/t3-autostart.sh; }
ln -s "$(command -v flock)" "$tmp/bin/flock"
cat > "$tmp/bin/pgrep" <<'MOCK'
#!/bin/bash
[[ "$*" == "-u $EUID -x t3|t3code" && ${running:-false} == true ]]
MOCK
chmod +x "$tmp/bin/pgrep"
run_hook
cat > "$tmp/bin/t3code" <<'MOCK'
#!/bin/bash
echo "$DISPLAY" >> "$HOME/launches"
if [[ -p "$HOME/block" ]]; then read -r < "$HOME/block"; fi
MOCK
chmod +x "$tmp/bin/t3code"
NESTOR_T3_AUTOSTART=false run_hook
HERMES_DESKTOP=false run_hook
DISPLAY='' run_hook
NESTOR_T3_PROFILES="$tmp/other" run_hook
running=true run_hook
[[ ! -e "$HOME/launches" ]]
if (( EUID == 0 )); then
    run_hook
    [[ ! -e "$HOME/launches" ]]
    echo 'Root guard passed. Run as desktop user for launch checks.'
    exit 0
fi

mkfifo "$HOME/block"
exec 8<>"$HOME/block"
run_hook &
pid=$!
for i in {1..100}; do
    [[ -s "$HOME/launches" ]] && break
    sleep 0.02
done
[[ -s "$HOME/launches" ]]
timeout 2 env PATH="$tmp/bin" /bin/bash desktop/t3-autostart.sh
echo done >&8
wait "$pid"
[[ $(cat "$HOME/launches") == :99 ]]
rm "$HOME/block" "$HOME/launches"
mkdir -p "$HOME/.t3/bin"
cat > "$HOME/.t3/bin/t3" <<'MOCK'
#!/bin/bash
if [[ "$*" == "serve --help" ]]; then exit "${probe_rc:-0}"; fi
echo "mock pairing output"
echo "$* $T3CODE_HOME $T3CODE_LAN $T3CODE_TAILSCALE_SERVE" >> "$HOME/launches"
exit "${server_rc:-0}"
MOCK
chmod +x "$HOME/.t3/bin/t3"
run_hook
[[ $(cat "$HOME/launches") == :99 ]]
rm "$HOME/launches"
export NESTOR_T3_AUTOSTART=cli
running=true run_hook
[[ ! -e "$HOME/launches" ]]
T3CODE_LAN=true T3CODE_TAILSCALE_SERVE=true run_hook > "$tmp/output" 2>&1
[[ ! -s "$tmp/output" ]]
expected="serve --host 127.0.0.1 --port 3773 --base-dir $HOME/.t3 $HOME/.t3 false false"
[[ $(cat "$HOME/launches") == "$expected" ]]
server_rc=1 run_hook 2>"$tmp/error"
[[ $(cat "$HOME/launches") == "$expected"$'\n'"$expected" ]]
rm "$HOME/launches"
NESTOR_T3_AUTOSTART=desktop run_hook
probe_rc=127 run_hook
[[ $(cat "$HOME/launches") == $':99\n:99' ]]
echo 'T3 autostart checks passed'
