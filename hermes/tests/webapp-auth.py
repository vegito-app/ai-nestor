#!/usr/bin/env python3
"""Offline contract for explicit Hermes Webapp provider bootstrap."""
import os
from pathlib import Path
import subprocess
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[2]


class WebappAuth(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.bin = Path(tmp.name)
        self.calls = self.bin / "calls"
        cli = self.bin / "hermes"
        cli.write_text('#!/bin/sh\nprintf "%s\\n" "$*" >> "$MOCK_CALLS"\nexit "${MOCK_STATUS:-0}"\n')
        cli.chmod(0o700)
        self.env = dict(os.environ, PATH=f"{self.bin}:{os.environ['PATH']}",
                        MOCK_CALLS=str(self.calls))
        self.env.pop("NESTOR_HERMES_WEBAPP_AUTH_PROVIDER", None)

    def invoke(self, **env):
        return subprocess.run(["bash", str(ROOT / "container-webapp-auth.sh")],
                              env=dict(self.env, **env), text=True, capture_output=True, timeout=5)

    def test_existing_config_is_default(self):
        result = self.invoke()
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertFalse(self.calls.exists())

    def test_basic_is_explicit_and_never_prompts_for_password(self):
        for _ in range(2):
            result = self.invoke(NESTOR_HERMES_WEBAPP_AUTH_PROVIDER="basic")
            self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(self.calls.read_text().splitlines(),
                         ["-p default plugins enable basic"] * 2)

    def test_invalid_provider_is_rejected(self):
        result = self.invoke(NESTOR_HERMES_WEBAPP_AUTH_PROVIDER="unknown")
        self.assertNotEqual(result.returncode, 0)
        self.assertFalse(self.calls.exists())

    def test_plugin_failure_is_not_ignored(self):
        result = self.invoke(NESTOR_HERMES_WEBAPP_AUTH_PROVIDER="basic", MOCK_STATUS="42")
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("hermes -p default webapp password", result.stderr)

    def test_bootstrap_before_gateway_and_installed_in_image(self):
        start = (ROOT / "container-agent-start.sh").read_text()
        self.assertLess(start.index("/usr/local/bin/nestor-webapp-auth.sh"),
                        start.index("hermes gateway run"))
        self.assertIn("container-webapp-auth.sh /usr/local/bin/nestor-webapp-auth.sh",
                      (ROOT / "Dockerfile").read_text())
        self.assertIn("NESTOR_HERMES_WEBAPP_AUTH_PROVIDER:",
                      (ROOT / "docker-compose.yml").read_text())


if __name__ == "__main__":
    unittest.main()
