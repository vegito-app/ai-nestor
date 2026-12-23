#!/usr/bin/env python3
"""Offline regression tests for Compose startup and Webapp readiness."""
import os
from pathlib import Path
import subprocess
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[2]


class StartupTests(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.bin = Path(self.tmp.name)
        self.calls = self.bin / "calls"
        self.env = dict(os.environ, PATH=f"{self.bin}:{os.environ['PATH']}",
                        NESTOR_DIR=str(ROOT), NESTOR_DOCKER_COMPOSE="docker compose",
                        NESTOR_SSH_BRIDGE="false", NESTOR_STARTUP_TIMEOUT="1",
                        MOCK_CALLS=str(self.calls))
        self.mock("docker", '''#!/bin/sh
echo "$*" >> "$MOCK_CALLS"
case "$*" in
    *"up "*) exit "${MOCK_UP_EXIT:-0}" ;;
    *"logs "*) exit 0 ;;
    *"ps "*) [ "${MOCK_EXITED:-0}" = 1 ] || echo fixture-container ;;
    *"exec "*nc*) exit 0 ;;
    *"exec "*) exit "${MOCK_HEALTH_EXIT:-0}" ;;
    *) exit 99 ;;
esac
''')
        self.mock("curl", '''#!/bin/sh
case "$*" in
    *:9229/api/status)
        [ "${MOCK_PROXY_FAIL:-0}" != 1 ] || exit 7 ;;
esac
[ "${MOCK_HTTP_FAIL:-0}" != 1 ] || exit 22
printf '%s' "$MOCK_BODY"
''')

    def mock(self, name, content):
        path = self.bin / name
        path.write_text(content)
        path.chmod(0o700)

    def launch(self, **overrides):
        return subprocess.run(["bash", str(ROOT / "docker-compose-up.sh")],
                              env=dict(self.env, **overrides), capture_output=True,
                              text=True, timeout=6)

    def probe(self, body, *args, **overrides):
        return subprocess.run(["sh", str(ROOT / "container-healthcheck.sh"),
                               *args], env=dict(self.env, MOCK_BODY=body, **overrides),
                              capture_output=True, text=True, timeout=6).returncode

    def test_up_failure_stops_before_polling(self):
        result = self.launch(MOCK_UP_EXIT="42")
        self.assertEqual(result.returncode, 42, result.stdout + result.stderr)
        self.assertNotIn("exec ", self.calls.read_text())

    def test_exited_container_fails(self):
        self.assertNotEqual(self.launch(MOCK_EXITED="1").returncode, 0)
        self.assertNotIn("exec ", self.calls.read_text())

    def test_unhealthy_times_out(self):
        result = self.launch(MOCK_HEALTH_EXIT="1")
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("Timeout", result.stdout + result.stderr)

    def test_healthy_succeeds(self):
        self.assertEqual(self.launch().returncode, 0)
        self.assertIn("up -d --force-recreate nestor", self.calls.read_text())
        self.assertIn("nestor-container-healthcheck.sh", self.calls.read_text())

    def test_status_checks_hermes_auth_gate(self):
        args = ("--webapp", "127.0.0.1", "9119")
        self.assertEqual(self.probe('{"auth_required":true,"auth_providers":["basic"]}', *args), 0)
        self.assertEqual(self.probe('{"auth_required":false,"auth_providers":[]}', *args), 0)
        for body in ('{"auth_required":true,"auth_providers":[]}', '{"other":"server"}', '<html>'):
            self.assertNotEqual(self.probe(body, *args), 0)
        self.assertNotEqual(self.probe('{"auth_required":true,"auth_providers":["nous"]}',
                                       *args, MOCK_HTTP_FAIL="1"), 0)

    def test_proxy_must_serve_status_too(self):
        body = '{"auth_required":true,"auth_providers":["basic"]}'
        self.assertEqual(self.probe(body, "--webapp-all"), 0)
        self.assertNotEqual(self.probe(body, "--webapp-all", MOCK_PROXY_FAIL="1"), 0)


if __name__ == "__main__":
    unittest.main()
