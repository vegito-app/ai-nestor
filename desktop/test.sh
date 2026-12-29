#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
export HOME="$tmp/home" NESTOR_DESKTOP_PACKAGES=false
state="$tmp/state"
mkdir -p "$HOME/.t3/userdata" "$HOME/.config/Codex" "$HOME/.codex"
echo initial > "$HOME/.config/Codex/Preferences"
touch "$HOME/.codex/auth.json" "$HOME/.config/Codex/SingletonLock"
python3 - "$state" <<'PY'
import os, sqlite3, subprocess, sys
from pathlib import Path
d = Path(sys.argv[1])
db = sqlite3.connect(Path.home()/".t3/userdata/statev2.sqlite")
db.execute("PRAGMA journal_mode=WAL")
db.execute("CREATE TABLE sample(value)")
db.execute("INSERT INTO sample VALUES (42)")
db.commit()
subprocess.run(["python3", "desktop/snapshot.py", str(d)], check=True)
copy = sqlite3.connect(d/"seed/.t3/userdata/statev2.sqlite")
assert copy.execute("SELECT value FROM sample").fetchone() == (42,)
assert not (d/"seed/.config/Codex/SingletonLock").exists()
assert not (d/"seed/.codex/auth.json").exists()
assert d.stat().st_mode & 0o777 == 0o700
PY
if python3 desktop/snapshot.py "$state" 2>/dev/null; then exit 1; fi
echo existing > "$HOME/.config/Codex/Preferences"
bash desktop/install.sh "$state"
grep -qx existing "$state"/previous.*/Codex/Preferences
grep -qx initial "$HOME/.config/Codex/Preferences"
echo changed > "$HOME/.config/Codex/Preferences"
bash desktop/install.sh "$state"
grep -qx changed "$state/profiles/.config/Codex/Preferences"
grep -qx initial "$state/seed/.config/Codex/Preferences"
export NESTOR_DIR="$PWD" NESTOR_GPU_MODE=none VERSION=test ENV_FILE=/dev/null
bash desktop/test-t3-autostart.sh
for mode in true false; do
    NESTOR_T3_AUTOSTART=cli NESTOR_KVM=$mode NESTOR_KVM_GID=123 bash docker-compose-up.sh --config --format json |
        python3 -c 'import json,sys
s=json.load(sys.stdin)["services"]["nestor"]
assert s["environment"]["NESTOR_T3_AUTOSTART"] == "cli"
assert s["environment"]["VEGITO_DOCKER_SOCKET"] == "/run/user/1000/docker.sock"
assert ("123" in s.get("group_add", [])) == (sys.argv[1]=="true")
assert any(d["target"]=="/dev/kvm" for d in s.get("devices", [])) == (sys.argv[1]=="true")' "$mode"
done

# A clean deployment uses the published image. Desktop remains opt-in.
for image in "" ai-nestor-local:desktop; do
    env -u NESTOR_T3_AUTOSTART -u NESTOR_PUBLIC_REPOSITORY -u NESTOR_DOCKER_PUBLIC_IMAGES_BASE_NAME \
        -u NESTOR_TESTS_IMAGE_LATEST -u NESTOR_TESTS_IMAGE_VERSION \
        NESTOR_IMAGE_VERSION="$image" docker compose --env-file /dev/null \
        -f docker-compose.yml -f docker-compose-dev.yml config --format json |
    python3 -c '
import json, sys
s = json.load(sys.stdin)["services"]
assert s["nestor"]["environment"]["NESTOR_T3_AUTOSTART"] == "desktop"
registry = "registry-public.vegito.app/vegito-app"
assert s["nestor"]["image"] == (sys.argv[1] or registry + "/vegito-ai-nestor:nestor-test")
assert s["robotframework"]["image"] == registry + "/vegito-ai-nestor:nestor-latest"
assert s["nestor-tests"]["image"] == registry + "/ai-nestor:tests-latest"
' "$image"
done
echo 'Desktop persistence and Compose checks passed'
