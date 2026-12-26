#!/usr/bin/env bash
set -euxo pipefail

# Namespace root maps to the Nestor user. No rootful host daemon allowed.
awk 'NR == 1 { ok = ($1 == 0 && $2 != 0 && $3 == 1) } END { exit !ok }' /proc/self/uid_map ||
    { echo "Expected a rootless UID mapping" >&2; exit 1; }
test -S /var/run/docker.sock
docker info --format '{{json .SecurityOptions}}' | grep -q 'name=rootless'
test -w /workspaces
install -d -m 0755 /run/sshd
install -m 0600 /run/agent-keys /run/sshd/authorized_keys
ssh-keygen -l -f /run/sshd/authorized_keys >/dev/null
key=/var/lib/bridge-keys/ssh_host_ed25519_key
if [[ ! -f "$key" ]]; then
    ssh-keygen -q -t ed25519 -N '' -f "$key"
fi
exec /usr/sbin/sshd -D -e -f /dev/null -h "$key" \
    -o UsePAM=yes -o AllowUsers=root -o PermitRootLogin=prohibit-password \
    -o AuthenticationMethods=publickey -o PasswordAuthentication=no \
    -o KbdInteractiveAuthentication=no -o AuthorizedKeysFile=/run/sshd/authorized_keys \
    -o 'Subsystem=sftp internal-sftp'
