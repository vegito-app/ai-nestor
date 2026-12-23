#!/usr/bin/env python3
"""Offline GPU selection and provisioning contract (no Docker daemon or sudo)."""
import os
import subprocess
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]


class GPUStartup(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.bin = Path(tmp.name)
        self.calls = self.bin / 'calls'
        self.env = dict(os.environ, PATH=f'{self.bin}:{os.environ["PATH"]}',
                        NESTOR_DIR=str(ROOT), NESTOR_DOCKER_COMPOSE='docker compose',
                        NESTOR_SSH_BRIDGE='false', NESTOR_GPU_MODE='nvidia',
                        NESTOR_CDI_PROVISION='true', NESTOR_STARTUP_TIMEOUT='1',
                        MOCK_CALLS=str(self.calls), DOCKER_HOST='unix:///var/run/docker.sock')
        self.env.pop('DOCKER_CONTEXT', None)
        self.mock('docker', '''#!/bin/sh
printf 'docker %s\n' "$*" >> "$MOCK_CALLS"
case "$*" in
  'info --format '*) echo '[]';;
  *'config'*) exit 0;;
  *'up -d --force-recreate nestor'*) exit 0;;
  *'logs '*) exit 0;;
  *'ps '*) echo fixture;;
  *'exec '*) exit 0;;
  *) exit 99;;
esac
''')
        self.mock('uname', '#!/bin/sh\necho Linux\n')
        self.mock('nvidia-ctk', '''#!/bin/sh
printf 'ctk %s\n' "$*" >> "$MOCK_CALLS"
if [ "${MOCK_CDI_EXISTS:-0}" = 1 ] || grep -q '^sudo ' "$MOCK_CALLS"; then
  echo 'vegito.app/gpu-dind=all'
fi
''')
        self.mock('sudo', '''#!/bin/sh
printf 'sudo %s\n' "$*" >> "$MOCK_CALLS"
exit "${MOCK_SUDO_STATUS:-0}"
''')
        self.mock('id', '#!/bin/sh\necho 1000\n')

    def mock(self, name, body):
        p = self.bin / name
        p.write_text(body)
        p.chmod(0o700)

    def run_launcher(self, *args, **env):
        result = subprocess.run(['bash', str(ROOT / 'docker-compose-up.sh'), *args],
                                env=dict(self.env, **env), text=True, capture_output=True, timeout=8)
        return result, self.calls.read_text() if self.calls.exists() else ''

    def test_preview_selects_cdi_without_host_changes(self):
        result, calls = self.run_launcher('--config', NESTOR_GPU_MODE='cdi-dind')
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn('docker-compose-cdi.yml', calls)
        self.assertNotIn('ctk ', calls)
        self.assertNotIn('sudo ', calls)
        self.assertNotIn('up -d', calls)

    def test_legacy_and_cpu_do_not_provision(self):
        result, calls = self.run_launcher('--config')
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn('docker-compose-nvidia.yml', calls)
        self.calls.unlink()
        result, calls = self.run_launcher('--config', NESTOR_GPU_MODE='none')
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertNotIn('docker-compose-nvidia.yml', calls)
        self.assertNotIn('docker-compose-cdi.yml', calls)
        self.assertNotIn('ctk ', calls)

    def test_preprovisioned_device_skips_sudo(self):
        result, calls = self.run_launcher(NESTOR_GPU_MODE='cdi-dind', MOCK_CDI_EXISTS='1')
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertLess(calls.index('ctk cdi list'), calls.index('up -d'))
        self.assertNotIn('sudo ', calls)

    def test_missing_device_is_provisioned_before_up(self):
        result, calls = self.run_launcher(NESTOR_GPU_MODE='cdi-dind')
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertLess(calls.index('sudo '), calls.index('up -d'))
        self.assertIn('--disable-hook=disable-device-node-modification', calls)
        self.assertIn('--vendor=vegito.app', calls)
        self.assertNotIn('nvidia.yaml', calls)

    def test_failed_provisioning_never_starts_container(self):
        result, calls = self.run_launcher(NESTOR_GPU_MODE='cdi-dind', MOCK_SUDO_STATUS='1')
        self.assertNotEqual(result.returncode, 0)
        self.assertNotIn('up -d', calls)
        self.assertIn('sudo /usr/bin/nvidia-ctk cdi generate', result.stderr)
        self.assertIn('--output=/var/run/cdi/vegito-gpu-dind.yaml', result.stderr)

    def test_remote_daemon_refused_before_provisioning(self):
        result, calls = self.run_launcher(NESTOR_GPU_MODE='cdi-dind', DOCKER_HOST='tcp://remote:2375')
        self.assertNotEqual(result.returncode, 0)
        self.assertNotIn('sudo ', calls)
        self.assertNotIn('up -d', calls)

    def test_explicit_preprovisioned_remote_mode(self):
        result, calls = self.run_launcher(NESTOR_GPU_MODE='cdi-dind', NESTOR_CDI_PROVISION='false',
                                          DOCKER_HOST='ssh://remote')
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertNotIn('ctk ', calls)
        self.assertNotIn('sudo ', calls)
        self.assertIn('up -d --force-recreate nestor', calls)

    def test_default_is_gpu_neutral(self):
        result, calls = self.run_launcher(NESTOR_GPU_MODE='')
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertNotIn('docker-compose-nvidia.yml', calls)
        self.assertNotIn('docker-compose-cdi.yml', calls)
        self.assertNotIn('ctk ', calls)
        self.assertNotIn('sudo ', calls)

    def test_make_preflight_preserves_previous_container(self):
        # The launcher must run before any destructive Make prerequisite.
        text = (ROOT / 'nestor.mk').read_text()
        target = next(x for x in text.splitlines() if x.startswith('nestor-container-up:'))
        self.assertNotIn('nestor-container-rm', target)
        make = (ROOT / 'Makefile').read_text()
        for name in ('server-restart:', 'server-rebuild:'):
            block = make.split(name, 1)[1].split('.PHONY', 1)[0]
            self.assertNotIn('nestor-container-rm', block)

    def test_make_overrides_not_duplicated(self):
        fixture = self.bin / 'Makefile'
        fixture.write_text(f'include {ROOT}/compose.mk\nprint:\n\t@printf "%s\\n" "$(NESTOR_DOCKER_COMPOSE)"\n')
        bridge = f'{ROOT}/ssh-bridge/docker-compose.host.yml'
        gpu = f'{ROOT}/docker-compose-cdi.yml'
        env = dict(self.env, NESTOR_GPU_MODE='cdi-dind', NESTOR_SSH_BRIDGE='true',
                   NESTOR_DOCKER_COMPOSE=f'docker compose -f {bridge} -f {gpu}')
        result = subprocess.run(['make', '-s', '-f', str(fixture), 'print'], cwd=ROOT,
                                env=env, capture_output=True, text=True, timeout=8)
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(result.stdout.count('ssh-bridge/docker-compose.host.yml'), 1)
        self.assertEqual(result.stdout.count('docker-compose-cdi.yml'), 1)

    def test_vscode_automatic_config_is_quiet(self):
        text = (ROOT / '.devcontainer/devcontainer.mk').read_text()
        self.assertNotIn('nestor-container-config-show', text)
        self.assertIn('nestor-container-config-check', text)
        self.assertIn('--config --quiet', (ROOT / 'compose.mk').read_text())

    def test_invalid_mode_never_starts(self):
        result, calls = self.run_launcher(NESTOR_GPU_MODE='invalid')
        self.assertNotEqual(result.returncode, 0)
        self.assertNotIn('up -d', calls)


if __name__ == '__main__':
    unittest.main()
