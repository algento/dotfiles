"""scripts/windows-install.ps1 를 격리된 임시 홈에서 확인한다 (Windows 전용, 설치·PATH 변경 없음)."""
import json
import os
import subprocess
import tempfile
import unittest
from pathlib import Path

SCRIPT = Path(__file__).resolve().parents[1] / "windows-install.ps1"


@unittest.skipUnless(os.name == "nt", "Windows PowerShell이 필요합니다")
class WindowsInstallTest(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        root = Path(temp.name)
        self.home, self.local, stubs = root / "home", root / "localappdata", root / "stubs"
        # 설치된 것처럼 보이는 빈 실행 파일을 두어 내려받기를 막는다.
        for exe in (self.home / ".local/bin/claude.exe",
                    self.local / "Programs/OpenAI/Codex/bin/codex.exe",
                    self.local / "agy/bin/agy.exe", stubs / "jq.cmd"):
            exe.parent.mkdir(parents=True, exist_ok=True)
            exe.write_bytes(b"")
        self.env = {**os.environ, "PATH": f"{stubs}{os.pathsep}{os.environ['PATH']}"}
        self.claude = self.home / ".claude"

    def run_script(self, *args):
        result = subprocess.run(
            ["powershell", "-NoProfile", "-ExecutionPolicy", "Bypass", "-File", str(SCRIPT),
             "-HomeDir", str(self.home), "-LocalAppData", str(self.local), "-SkipPath", *args],
            capture_output=True, text=True, errors="replace", env=self.env)
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        self.assertNotIn("installing:", result.stdout)
        return result.stdout

    def test_dry_run_writes_nothing(self):
        self.run_script("-DryRun")
        self.assertFalse(self.claude.exists())

    def test_adds_only_missing_settings_and_is_repeatable(self):
        self.claude.mkdir()
        (self.claude / "settings.json").write_text('{"theme": "dark", "custom": [1]}', encoding="utf-8")
        self.run_script()
        settings = json.loads((self.claude / "settings.json").read_text(encoding="utf-8"))
        self.assertEqual(settings["theme"], "dark")
        self.assertEqual(settings["custom"], [1])
        self.assertEqual(settings["statusLine"]["command"], "bash ~/.claude/statusline-command.sh")
        self.assertNotIn("permissions", settings)
        self.assertNotIn(b"\r", (self.claude / "statusline-command.sh").read_bytes())
        before = {p: p.read_bytes() for p in self.home.rglob("*") if p.is_file()}
        self.assertIn("nothing to add", self.run_script())
        self.assertEqual(before, {p: p.read_bytes() for p in self.home.rglob("*") if p.is_file()})


if __name__ == "__main__":
    unittest.main()
