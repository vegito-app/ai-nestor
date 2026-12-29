# Recreating Nestor with local desktop state

Run these commands from the AI-nestor checkout on the Docker host. Keep the
same absolute workspace path and the same user ID across recreations. Do not
share the state directory between running instances.

## Before the first replacement

Close T3 Code and ChatGPT if possible. In the old container, as the desktop
user, run this once from the checkout.

```sh
python3 desktop/snapshot.py "$PWD/.containers/nestor/desktop"
```

The snapshot refuses to overwrite an existing seed or active profiles.
SQLite backup includes committed WAL data. A live copy of Electron storage
is best effort. The seed includes local T3 and Codex databases, sessions,
settings and application storage. Browser SQLite databases, known login
files, T3 secrets, relay credentials and volatile locks are skipped.
Sign in again and check machine links after replacement. This does not
export cloud history. Treat the entire directory as sensitive, including
after login. Keep it on trusted storage, private to the desktop user.
Git and the image build context exclude the directory.

The first startup copies the seed to writable profiles. Later starts reuse
those profiles. Existing home directories are retained in previous.*
under the private directory. Do not run the installer in a live desktop.
NESTOR_DESKTOP_STATE defaults to auto (only enable with a state directory).
Set it to true to start fresh or false to skip integration. The Compose
mount updates the image's nestor-container-install.sh from the checkout.
NESTOR_CONTAINER_INSTALL must be enabled.

## Optional offline package cache

Under .containers/nestor/desktop/packages, place trusted amd64 installers
named t3code.deb (0.1.18) and chatgpt.deb (26.1218.51550). Include the eight
Debian 13 dependencies listed in desktop/packages.sha256. Fetch them with
apt-get download from signed Debian repositories. Verify the complete
cache with sha256sum -c from the package directory. The installer verifies
a root-owned private copy and skips installation if both apps are installed.
Review the pins when changing builds. No packages or personal data belong
in Git. Installation needs non-interactive sudo at container startup and
available apt dependencies. NESTOR_DESKTOP_PACKAGES=false disables it.
Check startup logs if either launcher is absent.

## T3 Code at Xpra startup

With an image containing the hook, Xpra starts T3 once per server, before
any client connects. Set `NESTOR_T3_AUTOSTART` in Compose to choose a mode.

* `desktop` (default) opens T3 Code graphically in Xpra when installed.
* `false` disables the hook.
* `cli` runs `~/.t3/bin/t3 serve` on 127.0.0.1:3773 without a
  browser or systemd. The bundled launcher needs the desktop package.
  If absent or its help probe fails, the hook tries `t3code` instead.
  A server failure after launch never triggers a second launch.

Both modes require the restored profiles and a non-root desktop session.
The hook skips an existing T3 process for that user. Stop the server before
switching modes. CLI pairing output is discarded. Connect recovery needs
the linked writable profile and its confirmed origin. The sanitized seed
alone requires relinking. No login or pairing command runs automatically.

## Host configuration

The default configuration leaves KVM optional. For a Linux Docker host with
a usable /dev/kvm, run the following in a host shell, keeping the existing
GPU and network options. The launcher derives the numeric group locally.
For a remote daemon, set NESTOR_KVM_GID explicitly from the daemon host.

```sh
test -c /dev/kvm
export NESTOR_KVM=true
export NESTOR_KVM_GID="$(stat -c %g /dev/kvm)"
make nestor-container-config-check
# Recreates the outer container. Run only after saving active work.
make nestor-container-up
```

A plain docker restart does not apply Compose changes. When invoking Compose
directly, include docker-compose-kvm.yml with the numeric group exported.
Do not enable KVM on hosts without this device.

## After replacement

Check the installed applications, links and socket from Nestor.

```sh
dpkg-query -W t3code chatgpt
readlink -f ~/.t3 ~/.codex ~/.config/Codex ~/.config/t3code-v2
test -S "$VEGITO_DOCKER_SOCKET"
docker info --format '{{json .SecurityOptions}}'
id
test -r /dev/kvm && test -w /dev/kvm
```

The outer group alone does not guarantee KVM access inside rootless DinD.
Check device permissions and the effective GID in the Android containers
before enabling acceleration. An unmapped GID may appear as 65534.
Avoid global permission changes. Keep software rendering when GPU/EGL
is unavailable. Restart the Vegito DevContainer from its own checkout
to regenerate its hardware profile. Verify Firebase ports, Vault health,
a Robot test and the backend independently. Appium HTTP 200 and a healthy
display do not prove Android readiness. Check adb devices, then
adb shell getprop sys.boot_completed and /tmp/.android-avd-ready.

Run bash desktop/test.sh to test the profile lifecycle and Compose renders
with and without KVM using an isolated temporary home.

## Local amd64 image with ChatGPT and T3 Code

From the repository root, use the same registry variables as the full
Nestor build. Populate the offline cache described above first.

```sh
docker buildx bake -f docker-bake.hcl --load vegito-nestor-desktop
docker run --rm --entrypoint dpkg-query ai-nestor-local:desktop -W chatgpt t3code
```

For the next planned recreation, add these environment settings to the
usual launch command, keeping the existing SSH, KVM and GPU options.

```sh
export NESTOR_IMAGE_VERSION=ai-nestor-local:desktop
export NESTOR_DESKTOP_STATE=true
export NESTOR_DESKTOP_PACKAGES=false
```

Keep NESTOR_CONTAINER_INSTALL enabled for profile linking. The builder
mounts only the packages directory and verifies the manifest offline.
Profiles remain in .containers/nestor/desktop on the host. A fresh login
or relay pairing may still be necessary. Rebuild after changing packages.
The desktop tag is local and excluded from public CI and Lite targets.
