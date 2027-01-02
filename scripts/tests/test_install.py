"""Check install.sh platform/shell selection without installing anything (--dry-run)."""
import os
import runpy
from pathlib import Path
import platform
import re
import shutil
import subprocess
import tempfile
import unittest
from unittest.mock import Mock, patch

INSTALL = Path(__file__).resolve().parents[1] / "install.sh"
UBUNTU_INSTALLERS = INSTALL.parent / "ubuntu"
MODULES = INSTALL.parent / "modules"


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


class BrewPathTests(unittest.TestCase):
    """새 장비에서 brew 모듈이 만든 경로를 뒤 모듈이 물려받는지 확인합니다."""

    @unittest.skipUnless(platform.system() == "Darwin" and Path("/opt/homebrew/bin/brew").exists(),
                         "Apple Silicon Homebrew 필요")
    def test_modules_after_brew_inherit_the_homebrew_path(self):
        with tempfile.TemporaryDirectory(prefix="dotfiles-brew-path-") as temp:
            scripts = Path(temp) / "scripts"
            shutil.copytree(INSTALL.parent / "lib", scripts / "lib")
            shutil.copy(INSTALL, scripts / "install.sh")
            (scripts / "modules").mkdir()
            for module in MODULES.glob("*.sh"):
                (scripts / "modules" / module.name).write_text("exit 0\n")
            (scripts / "modules/dotfiles.sh").write_text('echo "PATH=$PATH"\n')
            env = dict(os.environ, HOME=temp, PATH="/usr/bin:/bin:/usr/sbin:/sbin")
            result = subprocess.run(["/bin/bash", str(scripts / "install.sh"), "--profile", "macos"],
                                    env=env, text=True, capture_output=True, stdin=subprocess.DEVNULL)
            self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
            self.assertIn("PATH=/opt/homebrew/bin:", result.stdout)


class EnsureSudoTests(unittest.TestCase):
    """Homebrew 비대화형 설치 전에 관리자 인증을 확보하는지 확인합니다."""

    def run_ensure(self, sudo, *, tty=False, dry_run=False):
        with tempfile.TemporaryDirectory(prefix="dotfiles-sudo-") as temp:
            log = Path(temp) / "calls"
            stub = Path(temp) / "sudo"
            stub.write_text(f'#!/bin/bash\necho "$*" >> "{log}"\n{sudo}\n')
            stub.chmod(0o755)
            env = dict(os.environ, PATH=f"{temp}:{os.environ['PATH']}", DRY_RUN="1" if dry_run else "0")
            master = slave = None
            if tty:
                master, slave = os.openpty()
            try:
                result = subprocess.run(
                    ["/bin/bash", "-c", 'source "$1"; ensure_sudo', "_", str(INSTALL.parent / "lib/utils.sh")],
                    env=env, text=True, capture_output=True, stdin=slave if tty else subprocess.DEVNULL)
            finally:
                for fd in (master, slave):
                    if fd is not None:
                        os.close(fd)
            return result, log.read_text().splitlines() if log.exists() else []

    def test_existing_authentication_is_reused(self):
        result, calls = self.run_ensure("exit 0")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(calls, ["-n -v"])

    def test_without_a_terminal_it_stops_with_guidance(self):
        result, calls = self.run_ensure("exit 1")
        self.assertEqual(result.returncode, 1)
        self.assertIn("터미널에서 직접 실행", result.stdout + result.stderr)
        self.assertEqual(calls, ["-n -v"])

    def test_terminal_prompts_for_the_password(self):
        result, calls = self.run_ensure('[ "$1" != "-n" ]', tty=True)
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(calls, ["-n -v", "-v"])

    def test_dry_run_never_calls_sudo(self):
        result, calls = self.run_ensure("exit 1", dry_run=True)
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(calls, [])


class UbuntuDesktopInstallTests(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory(prefix="dotfiles-ubuntu-desktop-")
        self.addCleanup(temp.cleanup)
        self.bin = Path(temp.name)
        self.release = self.bin / "os-release"
        self.home = self.bin / "home"
        self.home.mkdir()
        self.env = dict(os.environ, HOME=str(self.home), PATH=f"{self.bin}:{os.environ['PATH']}",
                        OS_RELEASE_FILE=str(self.release),
                        DGX_RELEASE_FILE=str(self.bin / "no-dgx-release"),
                        # 테스트를 WSL에서 실행해도 일반 Ubuntu로 판별합니다.
                        PROC_VERSION_FILE=str(self.bin / "proc-version"))
        (self.bin / "proc-version").write_text("Linux version generic\n")
        self.stub("uname", 'printf "Linux\\n"')
        for command in ("sudo", "gnome-extensions", "gdbus"):
            self.stub(command, 'echo "unexpected command" >&2\nexit 99')

    def stub(self, command, script):
        path = self.bin / command
        path.write_text(f"#!/bin/bash\n{script}\n")
        path.chmod(0o755)

    def run_script(self, script, version, *args, dry_run=True):
        self.release.write_text(f'ID=ubuntu\nVERSION_ID="{version}"\n')
        argv = ["/bin/bash", str(script), *args]
        if dry_run:
            argv.append("--dry-run")
        result = subprocess.run(argv, env=self.env, text=True, capture_output=True,
                                stdin=subprocess.DEVNULL)
        self.assertNotIn("unexpected command", result.stderr)
        return result

    def test_release_entry_points_select_extension_and_common_modules(self):
        for version, uuid, apt_terminal in (("24.04", "forge@jmmaranan.com", ""),
                                            ("26.04", "o-tiling@oliwebd.github.com", "ghostty ")):
            with self.subTest(version=version):
                result = self.run_script(UBUNTU_INSTALLERS / f"install-{version}.sh", version)
                self.assertEqual(result.returncode, 0, result.stderr)
                self.assertIn(uuid, result.stdout)
                for module in ("brew", "core", "python", "rust", "fonts", "ubuntu_desktop"):
                    self.assertIn(f"modules/{module}.sh", result.stdout)
                self.assertIn(f"apt-get install -y {apt_terminal}ibus-hangul", result.stdout)
                self.assertNotIn("modules/terminals.sh", result.stdout)
                self.assertNotIn("apt-get install -y kitty", result.stdout)
                self.assertIn("snap install obsidian --classic", result.stdout)
                self.assertIn(f"gnome-settings.py {version}", result.stdout)

    def test_kitty_only_dry_run_leaves_ghostty_and_home_untouched(self):
        self.env["DRY_RUN"] = "1"
        for command in ("curl", "dpkg-query"):
            self.stub(command, 'echo "unexpected command" >&2; exit 99')
        result = self.run_script(MODULES / "terminals.sh", "24.04", "kitty", dry_run=False)
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn("kitty latest", result.stdout)
        self.assertIn("Would execute:", result.stdout)
        self.assertNotIn("Ghostty", result.stdout)
        self.assertFalse((self.home / ".local").exists())

    def test_brew_kitty_installs_then_upgrades_and_relinks_the_desktop_entry(self):
        prefix = self.bin / "brew-prefix"
        app = prefix / "Caskroom/kitty/0.51.1"
        (app / "bin").mkdir(parents=True)
        (prefix / "bin").mkdir()
        icon = app / "share/icons/hicolor/256x256/apps/kitty.png"
        icon.parent.mkdir(parents=True)
        icon.write_bytes(b"test icon")
        applications = app / "share/applications"
        applications.mkdir()
        for entry in ("kitty", "kitty-open"):
            (applications / f"{entry}.desktop").write_text(
                "[Desktop Entry]\nExec=kitty +open %U\nTryExec=kitty\nIcon=kitty\n")
        local_bin = self.home / ".local/bin"
        local_bin.mkdir(parents=True)
        for name in ("kitty", "kitten"):
            executable = app / "bin" / name
            executable.touch(mode=0o755)
            (prefix / "bin" / name).symlink_to(executable)
            (local_bin / name).symlink_to(self.home / ".local/kitty.app/bin" / name)
        calls = self.bin / "brew-calls"
        self.env.update(BREW_TEST_CALLS=str(calls), BREW_TEST_PREFIX=str(prefix))
        self.stub("brew", '''printf '%s\n' "$*" >> "$BREW_TEST_CALLS"
case "$*" in
    update) ;;
    'list --cask kitty') test -e "$BREW_TEST_PREFIX/installed" ;;
    'install --cask kitty') touch "$BREW_TEST_PREFIX/installed" ;;
    'upgrade --cask kitty') test -e "$BREW_TEST_PREFIX/installed" ;;
    --prefix) printf '%s\n' "$BREW_TEST_PREFIX" ;;
    *) exit 2 ;;
esac''')
        for _ in range(2):
            result = self.run_script(MODULES / "terminals.sh", "24.04", "kitty-brew", dry_run=False)
            self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(calls.read_text().splitlines(), [
            "update", "list --cask kitty", "install --cask kitty", "--prefix",
            "update", "list --cask kitty", "upgrade --cask kitty", "--prefix",
        ])
        desktop = (self.home / ".local/share/applications/kitty.desktop").read_text()
        self.assertIn(f'Exec="{prefix}/bin/kitty" +open %U', desktop)
        self.assertIn(f"TryExec={prefix}/bin/kitty", desktop)
        self.assertEqual((local_bin / "kitty").readlink(), prefix / "bin/kitty")
        self.assertEqual((self.home / ".local/share/icons/hicolor/256x256/apps/kitty.png").read_bytes(),
                         b"test icon")

    def test_desktop_uses_ubuntu_brewfiles_and_managed_python(self):
        self.stub("brew", 'echo "unexpected command" >&2; exit 99')
        self.stub("code", 'exit 0')
        self.env.update(DRY_RUN="1", UBUNTU_DESKTOP="1")
        for version in ("24.04", "26.04"):
            with self.subTest(version=version):
                result = self.run_script(MODULES / "brew.sh", version, dry_run=False)
                self.assertEqual(result.returncode, 0, result.stderr)
                self.assertIn("ubuntu-arm-2404/home/.Brewfile", result.stdout)
                self.assertIn("ubuntu-arm-2404/Brewfile.desktop", result.stdout)
                self.assertIn("Brewfile.vscode", result.stdout)
                self.assertNotIn("Brewfile.common", result.stdout)
                if version == "24.04":
                    self.assertIn("modules/terminals.sh kitty-brew", result.stdout)
                else:
                    self.assertNotIn("modules/terminals.sh kitty-brew", result.stdout)
                result = self.run_script(MODULES / "python.sh", version, dry_run=False)
                self.assertEqual(result.returncode, 0, result.stderr)
                self.assertIn("uv python install 3.11.15", result.stdout)
                self.assertNotIn("pyenv global", result.stdout)

    def test_configure_apps_copies_missing_files_and_preserves_existing_settings(self):
        code = self.home / ".config/Code/User/settings.json"
        existing_snippet = self.home / "vault/.obsidian/snippets/list_style.css"
        existing_snippet.parent.mkdir(parents=True)
        existing_snippet.write_text("existing obsidian snippet\n")
        self.env.update(XDG_CONFIG_HOME=str(self.home / ".config"),
                        OBSIDIAN_VAULT=str(self.home / "vault"), TARGET_SHELL="zsh")
        for _ in range(2):
            result = self.run_script(MODULES / "ubuntu_desktop.sh", "24.04",
                                     "configure-apps", dry_run=False)
            self.assertEqual(result.returncode, 0, result.stderr)
            self.assertEqual(existing_snippet.read_text(), "existing obsidian snippet\n")
            self.assertTrue(existing_snippet.with_name("table-styles.css").is_file())
            self.assertTrue(code.is_file())
            code.write_text("existing VS Code settings\n")
        self.assertEqual(code.read_text(), "existing VS Code settings\n")

    def test_wrong_release_stops_before_installation(self):
        result = self.run_script(UBUNTU_INSTALLERS / "install-26.04.sh", "24.04")
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("Ubuntu 26.04 전용", result.stderr)
        self.assertNotIn("Would execute", result.stdout)

    def test_legacy_vm_script_can_plan_forge_only(self):
        result = self.run_script(UBUNTU_INSTALLERS / "install.sh", "24.04", "--tiling")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn("forge@jmmaranan.com", result.stdout)
        self.assertNotIn("modules/brew.sh", result.stdout)
        result = self.run_script(UBUNTU_INSTALLERS / "install.sh", "24.04")
        self.assertNotEqual(result.returncode, 0)
        self.assertNotIn("Update and Upgrade", result.stdout)

    def test_common_bootstrap_keeps_tiling_optional(self):
        result = self.run_script(INSTALL, "24.04", "--ubuntu")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertNotIn("InstallRemoteExtension", result.stdout)
        result = self.run_script(INSTALL, "22.04", "--tiling")
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("24.04·26.04", result.stderr)

    @unittest.skipIf(os.geteuid() == 0, "GNOME 확장은 일반 사용자 세션에서 설치")
    def test_remote_install_reports_success_and_cancellation(self):
        self.stub("gnome-extensions", '[[ "$*" == "list" ]]')
        for status in ("successful", "cancelled"):
            with self.subTest(status=status):
                self.stub("gdbus", '[[ "${@: -1}" == "o-tiling@oliwebd.github.com" ]] || exit 99\n'
                          + f'printf "%s\\n" "(\'{status}\',)"')
                result = self.run_script(INSTALL, "26.04", "--tiling", dry_run=False)
                self.assertEqual(result.returncode == 0, status == "successful",
                                 result.stdout + result.stderr)
                output = result.stdout if status == "successful" else result.stderr
                self.assertIn("설치를 완료" if status == "successful" else "설치가 취소", output)

    @unittest.skipIf(os.geteuid() == 0, "GNOME 확장은 일반 사용자 세션에서 설치")
    def test_installed_extension_is_enabled_without_reinstalling(self):
        self.stub("gnome-extensions", """case "$*" in
    list) echo forge@jmmaranan.com ;;
    'list --enabled') ;;
    'enable forge@jmmaranan.com') echo "enabled Forge" ;;
    *) exit 99 ;;
esac""")
        result = self.run_script(INSTALL, "24.04", "--tiling", dry_run=False)
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        self.assertIn("enabled Forge", result.stdout)


class UbuntuGnomeSettingsTests(unittest.TestCase):
    def setUp(self):
        self.settings = runpy.run_path(str(UBUNTU_INSTALLERS / "gnome-settings.py"))

    def test_tiling_profiles_select_the_expected_stack_action(self):
        for version, stack_action in (("24.04", "con-stacked-layout-toggle"),
                                      ("26.04", "toggle-stacking-global")):
            with self.subTest(version=version):
                _, _, focus, move, stack, _ = self.settings["EXTENSIONS"][version]
                bindings = dict(self.settings["tiling_shortcuts"](focus, move, stack))
                self.assertEqual(len(bindings), 9)
                self.assertEqual(bindings[stack_action], "<Alt>comma")
                self.assertEqual(bindings[focus.format("down")], "<Alt>j")
                self.assertEqual(bindings[move.format("up")], "<Alt><Shift>k")

    def test_shortcut_preserves_aliases_and_is_idempotent(self):
        preferences = Mock()
        preferences.get_strv.side_effect = [["<Super>h"], ["<Super>h", "<Alt>h"]]
        for _ in range(2):
            self.settings["add_binding"](preferences, "focus-left", "<Alt>h")
        preferences.set_strv.assert_called_once_with("focus-left", ["<Super>h", "<Alt>h"])

    def test_kitty_launcher_uses_the_upstream_binary_without_local_bin_on_path(self):
        gio = Mock()
        gio.Settings.new.return_value.get_strv.return_value = []
        launcher = gio.Settings.new_with_path.return_value
        with tempfile.TemporaryDirectory(prefix="dotfiles kitty ") as home:
            executable = Path(home) / ".local/kitty.app/bin/kitty"
            executable.parent.mkdir(parents=True)
            executable.touch(mode=0o755)
            with patch.dict(os.environ, {"HOME": home, "PATH": "/usr/bin:/bin",
                                         "HOMEBREW_PREFIX": home + "/no-homebrew"}):
                self.settings["configure_launchers"](gio, "kitty")
        launcher.set_string.assert_any_call("command", f"'{executable}'")

    def test_kitty_launcher_prefers_homebrew_over_the_direct_install(self):
        gio = Mock()
        gio.Settings.new.return_value.get_strv.return_value = []
        launcher = gio.Settings.new_with_path.return_value
        with tempfile.TemporaryDirectory(prefix="dotfiles-kitty-brew-test-") as home:
            prefix = Path(home) / "brew"
            brewed_kitty = prefix / "bin/kitty"
            direct_kitty = Path(home) / ".local/kitty.app/bin/kitty"
            for executable in (brewed_kitty, direct_kitty):
                executable.parent.mkdir(parents=True)
                executable.touch(mode=0o755)
            with patch.dict(os.environ, {"HOME": home, "HOMEBREW_PREFIX": str(prefix)}):
                self.settings["configure_launchers"](gio, "kitty")
        launcher.set_string.assert_any_call("command", str(brewed_kitty))

    def test_hangul_append_preserves_the_current_input_sources(self):
        gio = Mock()
        keyboard = gio.Settings.new.return_value
        keyboard.get_value.return_value.unpack.return_value = [("xkb", "us"), ("xkb", "kr")]
        glib = Mock()
        self.settings["configure_hangul"](gio, glib)
        glib.Variant.assert_called_once_with("a(ss)", [("xkb", "us"), ("xkb", "kr"), ("ibus", "hangul")])
        keyboard.set_value.assert_called_once_with("sources", glib.Variant.return_value)


if __name__ == "__main__":
    unittest.main()
