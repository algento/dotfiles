"""Check install.sh platform/shell selection without installing anything (--dry-run)."""
import os
from pathlib import Path
import platform
import re
import subprocess
import tempfile
import unittest

INSTALL = Path(__file__).resolve().parents[1] / "install.sh"


def is_ubuntu():
    try:
        return "ID=ubuntu" in Path("/etc/os-release").read_text()
    except OSError:
        return False


@unittest.skipUnless(platform.system() == "Linux" and is_ubuntu(), "Ubuntu 전용 선택 규칙")
class InstallSelectionTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory(prefix="dotfiles-install-")
        self.addCleanup(self.temp.cleanup)
        self.release = Path(self.temp.name) / "dgx-release"

    def run_install(self, *args, spark, ok=True):
        if spark:
            self.release.write_text('DGX_NAME="DGX Spark"\n')
        else:
            self.release.unlink(missing_ok=True)
        env = dict(os.environ, DGX_RELEASE_FILE=str(self.release))
        result = subprocess.run(["/bin/bash", str(INSTALL), "--dry-run", *args],
                                env=env, text=True, capture_output=True, stdin=subprocess.DEVNULL)
        out = re.sub(r"\x1b\[[0-9;]*m", "", result.stdout + result.stderr)
        self.assertEqual(result.returncode == 0, ok, out)
        return out

    def test_spark_defaults_to_bash_with_rust_without_pyenv(self):
        out = self.run_install(spark=True)
        self.assertIn("플랫폼: spark", out)
        self.assertIn("기본 셸: bash", out)
        self.assertIn("modules/core.sh", out)
        self.assertIn("modules/rust.sh", out)
        self.assertNotIn("modules/python.sh", out)

    def test_spark_rejects_zsh(self):
        out = self.run_install("--core", "--shell", "zsh", spark=True, ok=False)
        self.assertIn("bash 구성만 지원", out)

    def test_spark_python_is_opt_in(self):
        out = self.run_install("--python", spark=True)
        self.assertIn("modules/python.sh", out)
        self.assertNotIn("modules/core.sh", out)

    def test_fonts_is_opt_in(self):
        self.assertNotIn("modules/fonts.sh", self.run_install(spark=True))
        out = self.run_install("--fonts", spark=True)
        self.assertIn("modules/fonts.sh", out)
        self.assertNotIn("modules/core.sh", out)

    def test_ubuntu_shell_choice(self):
        self.assertIn("기본 셸: bash", self.run_install("--core", "--shell", "bash", spark=False))
        out = self.run_install("--core", spark=False)
        self.assertIn("플랫폼: ubuntu-arm-2404", out)
        self.assertIn("기본 셸: zsh", out)

    def test_invalid_shell_is_rejected(self):
        self.run_install("--core", "--shell", "fish", spark=False, ok=False)

    def test_terminals_is_opt_in_and_post_setup_runs_with_dotfiles(self):
        default = self.run_install(spark=True)
        self.assertNotIn("modules/terminals.sh", default)
        self.assertIn("modules/post_setup.sh", default)
        out = self.run_install("--terminals", spark=True)
        self.assertIn("modules/terminals.sh", out)
        self.assertNotIn("modules/post_setup.sh", out)


if __name__ == "__main__":
    unittest.main()
