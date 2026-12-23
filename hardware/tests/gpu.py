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
  *'up -d nestor'*) exit 0;;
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
        self.assertIn('up -d nestor', calls)

    def test_invalid_mode_never_starts(self):
        result, calls = self.run_launcher(NESTOR_GPU_MODE='invalid')
        self.assertNotEqual(result.returncode, 0)
        self.assertNotIn('up -d', calls)


if __name__ == '__main__':
    unittest.main()
