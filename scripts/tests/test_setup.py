"""Exercise the public shell entry point against isolated checkouts and targets."""
import os
from pathlib import Path
import shutil
import subprocess
import tempfile
import unittest


class SetupTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory(prefix="dotfiles-setup-")
        self.addCleanup(self.temp.cleanup)
        self.base = Path(self.temp.name).resolve()
        self.repo = self.base / "relocated checkout"
        scripts = self.repo / "scripts"
        (scripts / "lib").mkdir(parents=True)
        original = Path(__file__).resolve().parents[1]
        for rel in ["setup.sh", "lib/paths.sh"]:
            shutil.copy2(original / rel, scripts / rel)
        self.target = self.base / "target with spaces"
        self.target.mkdir()
        self.platform = self.repo / "platform-configs/macos"
        self.write(self.platform / "home/.zshrc", "managed shell\n")
        self.write(self.platform / "nvim/.config/nvim/init.lua", "-- managed editor\n")
        self.app = self.repo / "app-configs/editor"
        self.write(self.app / "settings.json", '{"managed": true}\n')
        self.write(self.app / ".hidden", "hidden\n")
        self.write(self.app / "nested/config", "nested\n")

    def write(self, path, content):
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(content)

    def run_setup(self, *args, ok=True):
        env = dict(os.environ, HOME=str(self.target))
        result = subprocess.run(["/bin/bash", str(self.repo / "scripts/setup.sh"), *args],
                                cwd=self.base, env=env, text=True, capture_output=True)
        self.assertEqual(result.returncode == 0, ok, result.stdout + result.stderr)
        return result

    def test_platform_relocation_and_repeat(self):
        self.run_setup("platform", "macos")
        link = self.target / ".zshrc"
        self.assertTrue(link.is_symlink())
        self.assertEqual(link.read_text(), "managed shell\n")
        self.assertFalse(os.path.isabs(os.readlink(link)))
        before = link.lstat().st_mtime_ns
        self.run_setup("platform", "macos")
        self.assertEqual(link.lstat().st_mtime_ns, before)

    def test_platform_conflict_has_no_partial_changes(self):
        self.write(self.target / ".zshrc", "personal\n")
        self.run_setup("platform", "macos", ok=False)
        self.assertEqual((self.target / ".zshrc").read_text(), "personal\n")
        self.assertFalse((self.target / ".config").exists())

    def test_platform_selection_and_dry_run(self):
        self.run_setup("platform", "macos", "--package", "home", "--dry-run")
        self.assertEqual(list(self.target.iterdir()), [])
        self.run_setup("platform", "macos", "--package", "home")
        self.assertTrue((self.target / ".zshrc").is_symlink())
        self.assertFalse((self.target / ".config").exists())

    def test_platform_for_os_detects_dgx_spark(self):
        paths = self.repo / "scripts/lib/paths.sh"
        release = self.base / "dgx-release"
        cases = [(None, "ubuntu-arm-2404"), ('DGX_NAME="DGX Station"\n', "ubuntu-arm-2404"),
                 ('DGX_NAME="DGX Spark"\n', "spark")]
        for content, expected in cases:
            if content is None:
                release.unlink(missing_ok=True)
            else:
                release.write_text(content)
            result = subprocess.run(
                ["/bin/bash", "-c", 'source "$1"; platform_for_os Ubuntu', "_", str(paths)],
                env=dict(os.environ, DGX_RELEASE_FILE=str(release)),
                text=True, capture_output=True, check=True)
            self.assertEqual(result.stdout.strip(), expected)

    def test_app_backup_hidden_files_and_repeat(self):
        self.write(self.target / "settings.json", "personal\n")
        self.run_setup("app", "editor", "--target", str(self.target))
        self.assertEqual((self.target / "settings.json").read_bytes(), (self.app / "settings.json").read_bytes())
        self.assertEqual((self.target / ".hidden").read_text(), "hidden\n")
        backups = list((self.target / ".dotfiles-backup").glob("*/settings.json"))
        self.assertEqual(len(backups), 1)
        self.assertEqual(backups[0].read_text(), "personal\n")
        before = (self.target / "settings.json").stat().st_mtime_ns
        result = self.run_setup("app", "editor", "--target", str(self.target))
        self.assertIn("0 file(s)", result.stdout)
        self.assertEqual((self.target / "settings.json").stat().st_mtime_ns, before)
        self.assertEqual(list((self.target / ".dotfiles-backup").glob("*/settings.json")), backups)

    def test_app_dry_run_and_selection(self):
        self.write(self.target / "settings.json", "personal\n")
        args = ("app", "editor", "--target", str(self.target), "--file", "settings.json")
        self.run_setup(*args, "--dry-run")
        self.assertEqual((self.target / "settings.json").read_text(), "personal\n")
        self.assertFalse((self.target / ".dotfiles-backup").exists())
        self.run_setup(*args)
        self.assertFalse((self.target / ".hidden").exists())

    def test_app_does_not_follow_destination_symlink(self):
        external = self.base / "personal.json"
        external.write_text("keep\n")
        (self.target / "settings.json").symlink_to(external)
        self.run_setup("app", "editor", "--target", str(self.target), "--file", "settings.json")
        self.assertEqual(external.read_text(), "keep\n")
        self.assertFalse((self.target / "settings.json").is_symlink())
        backup = next((self.target / ".dotfiles-backup").glob("*/settings.json"))
        self.assertTrue(backup.is_symlink())

    def test_nested_symlink_conflict_prevents_all_writes(self):
        external = self.base / "external"
        external.mkdir()
        (self.target / "nested").symlink_to(external, target_is_directory=True)
        self.run_setup("app", "editor", "--target", str(self.target), ok=False)
        self.assertFalse((self.target / "settings.json").exists())
        self.assertEqual(list(external.iterdir()), [])

    def test_source_symlink_is_rejected(self):
        (self.app / "settings.json").unlink()
        (self.app / "settings.json").symlink_to(self.app / ".hidden")
        self.run_setup("app", "editor", "--target", str(self.target), ok=False)
        self.assertEqual(list(self.target.iterdir()), [])

    def test_invalid_selections_do_not_change_target(self):
        for args in [
            ("app", "editor"),
            ("app", "editor", "--target", str(self.target), "--file", "../secret"),
            ("platform", "../macos"),
            ("platform", "macos", "--package", "../home"),
            ("platform", "windows11"),
            ("app", "editor", "--target", str(self.target), "--package", "home"),
            ("platform", "macos", "--target"),
        ]:
            with self.subTest(args=args):
                self.run_setup(*args, ok=False)
        self.assertEqual(list(self.target.iterdir()), [])


if __name__ == "__main__":
    unittest.main()
