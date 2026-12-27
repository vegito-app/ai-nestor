#!/bin/bash
# Called before launching the desktop. Never replace a live profile in place.
set -euo pipefail
umask 077
root=${1:?missing desktop state directory}
[[ "$root" = /* && ! -L "$root" ]] || exit 1
mkdir -p "$root"
[[ -O "$root" ]] || exit 1
chmod 700 "$root"
exec 9>"$root/install.lock"
flock -n 9 || { echo "Desktop setup already running" >&2; exit 1; }

if [[ ! -d "$root/profiles" ]]; then
    stage=$(mktemp -d "$root/.bootstrap.XXXXXXXX")
    if [[ -d "$root/seed" ]]; then
        cp -a --reflink=auto "$root/seed/." "$stage/"
    fi
    mv -T "$stage" "$root/profiles"
fi

for name in .t3 .codex .config/Codex .config/t3code-v2 .local/share/com.t3tools.T3Code; do
    src="$HOME/$name"
    dst="$root/profiles/$name"
    mkdir -p "$(dirname "$src")" "$(dirname "$dst")"
    if [[ -L "$src" ]]; then
        [[ "$(readlink -f "$src")" == "$dst" ]] || { echo "Unexpected link: $src" >&2; exit 1; }
        continue
    fi
    if [[ -e "$src" ]]; then
        [[ -d "$src" ]] || exit 1
        if [[ ! -e "$dst" ]]; then
            cp -a "$src" "$dst"
        fi
        backup=$(mktemp -d "$root/previous.XXXXXXXX")
        mv "$src" "$backup/"
    fi
    mkdir -p "$dst"
    ln -s "$dst" "$src"
done

mkdir -p "$HOME/.local/bin"
for bin in t3 codex; do
    target="$HOME/.t3/bin/t3"
    if [[ "$bin" == codex ]]; then target="$HOME/.codex/packages/standalone/current/bin/codex"; fi
    if [[ -x "$target" && ! -e "$HOME/.local/bin/$bin" && ! -L "$HOME/.local/bin/$bin" ]]; then
        ln -s "$target" "$HOME/.local/bin/$bin"
    fi
done

# Only install the specific local archives selected by the operator.
# Verify a root-owned copy before giving it to apt, never a mutable bind path.
[[ "${NESTOR_DESKTOP_PACKAGES:-true}" == true && -d "$root/packages" ]] || exit 0
[[ "$(dpkg --print-architecture)" == amd64 ]] || exit 0
installed() {
    [[ "$(dpkg-query -W -f='${Status}' "$1" 2>/dev/null || true)" == 'install ok installed' ]]
}
if installed chatgpt && installed t3code; then
    exit 0
fi
# Do not install arbitrary files from the workspace. The checked-in manifest
# pins both applications and the Debian 13 dependencies missing in Nestor.
manifest="$(dirname "$0")/packages.sha256"
sudo -n bash -eu -c '
    dir=$(mktemp -d)
    trap "rm -rf -- $dir" EXIT
    cd "$dir"
    while read -r hash file; do
        [[ "$file" =~ ^[a-zA-Z0-9._+-]+\.deb$ ]] || exit 1
        cp -P -- "$1/$file" "$file"
        [[ -f "$file" && ! -L "$file" ]] || exit 1
        echo "$hash  $file" | sha256sum -c -
    done
    DEBIAN_FRONTEND=noninteractive apt-get install -y --no-remove --no-download \
        --no-install-recommends "$dir"/*.deb
' bash "$root/packages" < "$manifest"
