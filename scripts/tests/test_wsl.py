"""WSL 전용 설정과 설치 분기를 격리된 임시 홈에서 확인한다."""
import os
from pathlib import Path
import shutil
import subprocess
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[2]


@unittest.skipUnless(os.name == "posix" and shutil.which("stow"), "bash와 GNU Stow가 필요합니다")
class WslTests(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory(prefix="dotfiles-wsl-")
        self.addCleanup(temp.cleanup)
        self.base = Path(temp.name)
        self.home = self.base / "home"
        self.home.mkdir()

    def run_dotfiles(self, proc_version):
        version = self.base / "proc-version"
        version.write_text(proc_version)
        release = self.base / "os-release"
        release.write_text("ID=ubuntu\nVERSION_ID=24.04\n")
        # macOS에서 실행해도 Linux로 판별하게 합니다.
        uname = self.base / "bin/uname"
        uname.parent.mkdir(exist_ok=True)
        uname.write_text("#!/bin/sh\necho Linux\n")
        uname.chmod(0o755)
        env = dict(os.environ, HOME=str(self.home), PROC_VERSION_FILE=str(version),
                   PATH=f"{uname.parent}:{os.environ['PATH']}",
                   OS_RELEASE_FILE=str(release), DGX_RELEASE_FILE=str(self.base / "none"),
                   UBUNTU_DESKTOP="0", DRY_RUN="0")
        result = subprocess.run(["bash", str(ROOT / "scripts/modules/dotfiles.sh")],
                                env=env, capture_output=True, text=True)
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)

    def test_wsl_links_overlay_without_gui_packages(self):
        self.run_dotfiles("Linux version microsoft-standard-WSL2")
        self.assertTrue((self.home / ".zshrc.wsl").exists())
        self.assertTrue((self.home / ".zshrc").exists())
        for name in ("kitty", "ghostty", "mpv"):
            self.assertFalse((self.home / ".config" / name).exists(), name)

    def test_plain_ubuntu_is_unchanged(self):
        self.run_dotfiles("Linux version generic")
        self.assertFalse((self.home / ".zshrc.wsl").exists())
        self.assertTrue((self.home / ".config/kitty").exists())

    def test_open_converts_paths_and_keeps_urls(self):
        stubs = self.base / "stubs"
        stubs.mkdir()
        log = self.base / "opened"
        for name, body in (("wslpath", 'echo "W:$2"'), ("explorer.exe", f'echo "$1" >> "{log}"; exit 1')):
            (stubs / name).write_text(f"#!/bin/sh\n{body}\n")
            (stubs / name).chmod(0o755)
        script = ROOT / "platform-configs/wsl/home/.wsl/bin/open"
        env = dict(os.environ, PATH=f"{stubs}:{os.environ['PATH']}")
        for target in ("/tmp/a b", "https://example.test/?a=1&b=2"):
            subprocess.run(["sh", str(script), target], env=env, check=True)
        self.assertEqual(log.read_text().splitlines(), ["W:/tmp/a b", "https://example.test/?a=1&b=2"])


if __name__ == "__main__":
    unittest.main()
