#!/bin/sh
# Offline. No Docker daemon, workstation env file or real lease.
set -eu
cd "$(dirname "$0")/.."
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
compose() {
  env -i PATH="$PATH" HOME="$tmp" PWD="$PWD" HERMES_MATTERMOST_ADMIN_USER_ID=fixture ENV_FILE=/dev/null NESTOR_GITHUB_DIR=/tmp/fixture \
    AI_UID=1001 AI_GID=1001 METRICS_UID=1002 METRICS_GID=1002 \
    BROKER_IMAGE=fixture VAULT_ADDR=https://vault.invalid \
    docker compose --env-file /dev/null "$@" config --format json
}
compose -f docker-compose.github-issuers.yml > "$tmp/broker"
compose -f docker-compose.yml -f docker-compose.github.yml > "$tmp/client"
pkg=nestor/cmd/nestor-github
[ ! -f nestor-github/issuer.go ] || pkg=nestor-github
sed "s|/run/ai-nestor-github/installation.json|$tmp/installation.json|" "$pkg/main.go" > "$tmp/main.go"
cp "$pkg/issuer.go" "$tmp/"
CGO_ENABLED=0 GOPROXY=off go build -o "$tmp/helper" "$tmp/main.go" "$tmp/issuer.go"
python3 - "$tmp" <<'PY'
import datetime, json, os, pathlib, subprocess, sys
root = pathlib.Path(sys.argv[1])
services = json.loads((root/'broker').read_text())['services']
assert len(services) == 2
for role, service in services.items():
    assert service['command'] == [role, '/input', '/output'] + (['production-lab'] if role == 'ai-nestor' else [])
    assert service['read_only'] and not service.get('privileged')
    assert {(v['source'],v['target'],v.get('read_only',False)) for v in service['volumes']} == {
        ('/run/github-input-'+role,'/input',True),('/run/github-output-'+role,'/output',False)}
client = json.loads((root/'client').read_text())['services']['nestor']
assert any(v['source']=='/tmp/fixture' and v['read_only'] and v['target']=='/run/ai-nestor-github' for v in client['volumes'])
env = {k:v.replace('/usr/local/bin/nestor-github',str(root/'helper')) for k,v in client['environment'].items() if k.startswith('GIT_CONFIG_')}
env.update(PATH=os.environ['PATH'], HOME=str(root), GIT_CONFIG_NOSYSTEM='1', GIT_TERMINAL_PROMPT='0')
os.umask(0o077)
expiry = datetime.datetime.now(datetime.timezone.utc)+datetime.timedelta(hours=1)
(root/'installation.json').write_text(json.dumps(dict(role='ai-nestor',token='fixture',expires_at=expiry.isoformat())))
for repo in ['production-lab','other']:
    proc = subprocess.run(['git','credential','fill'], cwd=root, env=env, capture_output=True,
        input=f'url=https://github.com/vegito-app/{repo}.git\n\n'.encode())
    if repo=='production-lab':
        assert proc.returncode==0 and b'password=fixture\n' in proc.stdout
    else:
        assert proc.returncode!=0 and not proc.stdout
PY
