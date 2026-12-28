"""scripts/windows.ps1 를 격리된 임시 홈·저장소에서 확인한다 (Windows 전용)."""
import os
import shutil
import subprocess
import tempfile
import unittest
from pathlib import Path

SCRIPT = Path(__file__).resolve().parents[1] / "windows.ps1"
SOURCE = SCRIPT.parents[1] / "platform-configs" / "windows11"


@unittest.skipUnless(os.name == "nt", "Windows PowerShell이 필요합니다")
class WindowsSyncTest(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        root = Path(temp.name)
        self.repo, self.home, self.appdata = root / "repo", root / "home", root / "appdata"
        self.docs, self.startup = root / "documents", root / "startup"
        self.local = root / "localappdata"
        for name in ("vscode", "git", "autohotkey", "wezterm", "windows-terminal", "powertoys"):
            shutil.copytree(SOURCE / name, self.repo / "platform-configs/windows11" / name)
        self.home.mkdir()
        (self.home / ".gitconfig").write_text(
            '[user]\n\tname = Tester\n\temail = tester@example.test\n'
            '[credential "https://git.example.test"]\n\tprovider = bitbucket\n',
            encoding="utf-8",
        )

    def run_script(self, *args):
        return subprocess.run(
            ["powershell", "-NoProfile", "-ExecutionPolicy", "Bypass", "-File", str(SCRIPT), *args,
             "-RepoRoot", str(self.repo), "-HomeDir", str(self.home), "-AppData", str(self.appdata), *self.folders()],
            capture_output=True, text=True, errors="replace",
        )

    def folders(self):
        return ["-LocalAppData", str(self.local), "-DocumentsDir", str(self.docs), "-StartupDir", str(self.startup)]

    def snapshot(self):
        return {p: p.read_bytes() for base in (self.home, self.appdata, self.repo, self.docs, self.startup, self.local)
                for p in base.rglob("*") if p.is_file()}

    def git_value(self, key):
        env = {**os.environ, "HOME": str(self.home), "USERPROFILE": str(self.home),
               "GIT_CONFIG_NOSYSTEM": "1"}
        return subprocess.run(["git", "config", "--global", "--includes", key],
                              capture_output=True, text=True, env=env).stdout.strip()

    def test_repo_root_defaults_to_script_location(self):
        result = subprocess.run(
            ["powershell", "-NoProfile", "-ExecutionPolicy", "Bypass", "-File", str(SCRIPT), "status",
             "-HomeDir", str(self.home), "-AppData", str(self.appdata), *self.folders()],
            capture_output=True, text=True, errors="replace",
        )
        self.assertEqual(result.returncode, 0, result.stderr)

    def test_dry_run_changes_nothing(self):
        before = self.snapshot()
        result = self.run_script("apply", "-DryRun")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(self.snapshot(), before)

    def test_apply_keeps_identity_and_backs_up(self):
        result = self.run_script("apply")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(self.git_value("user.email"), "tester@example.test")
        self.assertEqual(self.git_value("credential.https://git.example.test.provider"), "bitbucket")
        self.assertNotIn("tester@", (self.home / ".gitconfig").read_text(encoding="utf-8"))
        self.assertTrue((self.appdata / "Code/User/settings.json").is_file())
        self.assertEqual(len(list((self.home / ".dotfiles-backup").rglob(".gitconfig"))), 1)
        local = (self.home / ".gitconfig.local").read_bytes()
        self.assertEqual(self.run_script("apply").returncode, 0)
        self.assertEqual((self.home / ".gitconfig.local").read_bytes(), local)

    def test_apply_installs_autohotkey_once(self):
        self.assertEqual(self.run_script("apply").returncode, 0)
        self.assertTrue((self.docs / "AutoHotkey/win2mac.ahk").is_file())
        self.assertTrue((self.startup / "win2mac.lnk").is_file())
        self.assertEqual(self.run_script("apply").returncode, 0)
        self.assertEqual([p.name for p in self.startup.iterdir()], ["win2mac.lnk"])

    def test_app_settings_only_when_app_folder_exists(self):
        terminal = self.local / "Packages/Microsoft.WindowsTerminal_8wekyb3d8bbwe/LocalState"
        self.assertEqual(self.run_script("apply").returncode, 0)
        self.assertFalse(self.local.exists())
        terminal.mkdir(parents=True)
        self.assertEqual(self.run_script("apply").returncode, 0)
        self.assertTrue((terminal / "settings.json").is_file())

    def test_backup_refuses_sensitive_content(self):
        repo_file = self.repo / "platform-configs/windows11/git/.gitconfig"
        before = repo_file.read_bytes()
        result = self.run_script("backup")
        self.assertEqual(result.returncode, 2, result.stdout + result.stderr)
        self.assertEqual(repo_file.read_bytes(), before)


if __name__ == "__main__":
    unittest.main()
