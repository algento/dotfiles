import json
import os
from pathlib import Path
import re
import shutil
import subprocess
import tempfile
import unittest


STATUSLINE = (Path(__file__).resolve().parents[2] /
              "platform-configs/common/agents/.claude/statusline-command.sh")


@unittest.skipUnless(shutil.which("jq"), "statusline requires jq")
class StatuslineTests(unittest.TestCase):
    def render(self, payload):
        with tempfile.TemporaryDirectory(prefix="dotfiles-statusline-") as home:
            result = subprocess.run(
                ["/bin/bash", str(STATUSLINE)], input=json.dumps(payload),
                cwd=home, env=dict(os.environ, HOME=home), text=True,
                capture_output=True, check=True,
            )
        self.assertEqual(result.stderr, "")
        return result.stdout.rstrip("\n")

    def test_claude_displays_remaining_allowance_and_colors(self):
        output = self.render({"rate_limits": {
            "five_hour": {"used_percentage": 25},
            "seven_day": {"used_percentage": 80},
        }})
        self.assertEqual(output, "5h left \x1b[32m75%\x1b[0m weekly left \x1b[31m20%\x1b[0m")

    def test_claude_handles_boundaries_fractional_and_missing_limits(self):
        for field, used, expected in (
            ("five_hour", 0, "5h left 100%"),
            ("seven_day", 100, "weekly left 0%"),
            ("five_hour", 49.5, "5h left 51%"),
        ):
            with self.subTest(field=field, used=used):
                output = self.render({"rate_limits": {field: {"used_percentage": used}}})
                self.assertEqual(re.sub(r"\x1b\[[0-9;]*m", "", output), expected)
        self.assertEqual(self.render({}), "")

    def test_antigravity_quota_and_context_keep_their_meaning(self):
        output = self.render({
            "context_window": {"used_percentage": 25},
            "quota": {"gemini-pro": {"remaining_fraction": 0.75, "reset_in_seconds": 3600}},
        })
        self.assertEqual(re.sub(r"\x1b\[[0-9;]*m", "", output), "ctx 25% | pro left 75%(1h)")
