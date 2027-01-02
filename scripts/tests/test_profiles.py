"""Tests for environment detection, profile layer resolution, and layered shell configs."""
import os
from pathlib import Path
import subprocess
import tempfile
import unittest


REPO_ROOT = Path(__file__).resolve().parents[2]
SETUP_SH = REPO_ROOT / "scripts/setup.sh"
DETECT_SH = REPO_ROOT / "scripts/lib/detect.sh"
PROFILES_SH = REPO_ROOT / "scripts/lib/profiles.sh"


class DetectTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory(prefix="dotfiles-detect-")
        self.addCleanup(self.temp.cleanup)
        self.base = Path(self.temp.name).resolve()

    def run_detect(self, extra_env):
        env = {
            "PATH": os.environ.get("PATH", "/usr/bin:/bin"),
            "HOME": str(self.base),
            "OS_RELEASE_FILE": str(self.base / "missing-os-release"),
            "DGX_RELEASE_FILE": str(self.base / "missing-dgx-release"),
            "PROC_VERSION_FILE": str(self.base / "missing-proc-version"),
        }
        env.update(extra_env)
        cmd = (
            'source "$1"; detect_environment; '
            'printf "%s|%s|%s|%s|%s|%s|%s\\n" '
            '"$DOT_OS" "$DOT_ARCH" "$DOT_DISTRO" "$DOT_OS_VERSION" '
            '"$DOT_IS_WSL" "$DOT_HAS_DESKTOP" "$DOT_PROFILE"'
        )
        result = subprocess.run(
            ["/bin/bash", "-c", cmd, "_", str(DETECT_SH)],
            env=env,
            text=True,
            capture_output=True,
            check=True,
        )
        return result.stdout.strip().split("|")

    def test_detects_macos_arm64_and_amd64(self):
        for raw_arch, expected_arch in [("arm64", "arm64"), ("x86_64", "amd64")]:
            got = self.run_detect({
                "DOT_UNAME_S": "Darwin",
                "DOT_UNAME_M": raw_arch,
                "DOT_OS_VERSION_OVERRIDE": "15.4",
            })
            self.assertEqual(got, ["macos", expected_arch, "darwin", "15.4", "0", "1", "macos"])

    def test_detects_dgx_spark(self):
        os_rel = self.base / "os-release"
        os_rel.write_text('ID=ubuntu\nVERSION_ID="24.04"\n')
        dgx_rel = self.base / "dgx-release"
        dgx_rel.write_text('DGX_NAME="DGX Spark"\n')
        got = self.run_detect({
            "DOT_UNAME_S": "Linux",
            "DOT_UNAME_M": "aarch64",
            "OS_RELEASE_FILE": str(os_rel),
            "DGX_RELEASE_FILE": str(dgx_rel),
        })
        self.assertEqual(got, ["linux", "arm64", "dgx", "24.04", "0", "0", "spark"])

    def test_detects_wsl_ubuntu(self):
        os_rel = self.base / "os-release"
        os_rel.write_text('ID=ubuntu\nVERSION_ID="24.04"\n')
        proc_ver = self.base / "proc-version"
        proc_ver.write_text("Linux version 6.6.87-microsoft-standard-WSL2\n")
        got = self.run_detect({
            "DOT_UNAME_S": "Linux",
            "DOT_UNAME_M": "x86_64",
            "OS_RELEASE_FILE": str(os_rel),
            "PROC_VERSION_FILE": str(proc_ver),
        })
        self.assertEqual(got, ["linux", "amd64", "ubuntu", "24.04", "1", "0", "wsl"])

    def test_detects_ubuntu_desktop_2604(self):
        os_rel = self.base / "os-release"
        os_rel.write_text('ID=ubuntu\nVERSION_ID="26.04"\n')
        got = self.run_detect({
            "DOT_UNAME_S": "Linux",
            "DOT_UNAME_M": "x86_64",
            "OS_RELEASE_FILE": str(os_rel),
            "XDG_CURRENT_DESKTOP": "ubuntu:GNOME",
        })
        self.assertEqual(got, ["linux", "amd64", "ubuntu", "26.04", "0", "1", "linux-desktop"])


class ProfileSetupAndShellTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory(prefix="dotfiles-profile-")
        self.addCleanup(self.temp.cleanup)
        self.base = Path(self.temp.name).resolve()

    def run_profile_setup(self, profile, target, *extra_args, ok=True):
        env = dict(os.environ, HOME=str(target))
        result = subprocess.run(
            ["/bin/bash", str(SETUP_SH), "profile", profile, "--target", str(target), *extra_args],
            cwd=self.base,
            env=env,
            text=True,
            capture_output=True,
        )
        self.assertEqual(result.returncode == 0, ok, result.stdout + result.stderr)
        return result

    def test_profile_layers_order(self):
        cases = {
            "macos": ["os/macos", "common", "profiles/macos", "desktop"],
            "linux-desktop": ["os/linux", "common", "profiles/linux-desktop", "desktop"],
            "wsl": ["os/linux", "common", "profiles/wsl"],
            "spark": ["os/linux", "common", "profiles/spark"],
        }
        for profile, expected in cases.items():
            result = subprocess.run(
                ["/bin/bash", "-c", 'source "$1"; profile_layers "$2"', "_", str(PROFILES_SH), profile],
                text=True,
                capture_output=True,
                check=True,
            )
            self.assertEqual(result.stdout.strip().splitlines(), expected)

    def test_all_profiles_stow_cleanly_without_folding(self):
        common_files = [
            ".config/starship.toml",
            ".config/shell/env.sh",
            ".config/shell/aliases.sh",
            ".config/shell/functions.sh",
            ".config/shell/fzf.sh",
            ".config/bat/config",
            ".config/bat/themes/Catppuccin Mocha.tmTheme",
            ".config/lazygit/config.yml",
            ".config/lazydocker/config.yml",
            ".config/yazi/yazi.toml",
            ".gitconfig",
            ".gitignore",
            ".tmux.conf",
            ".editorconfig",
            ".markdownlint-cli2.yaml",
            ".cmake-format.yaml",
            ".gdbinit",
            ".vimrc",
        ]
        desktop_files = [
            ".config/mpv/mpv.conf",
            ".config/ghostty/config",
            ".config/kitty/kitty.conf",
            ".config/kitty/current-theme.conf",
        ]
        expected_files = {
            "macos": [
                ".bashrc",
                ".zshenv",
                ".zshrc",
                ".config/git/os.gitconfig",
                ".config/shell/profile-env.sh",
                ".config/shell/profile.sh",
                ".config/tmux/profile.conf",
                ".config/ghostty/profile.conf",
                ".config/kitty/profile.conf",
                ".config/aerospace/aerospace.toml",
                ".config/karabiner/karabiner.json",
                ".config/nvim/init.lua",
                ".vale.ini",
                *common_files,
                *desktop_files,
            ],
            "linux-desktop": [
                ".bash_profile",
                ".bashrc",
                ".inputrc",
                ".config/git/os.gitconfig",
                ".config/shell/profile-env.sh",
                ".config/shell/profile.sh",
                ".config/ghostty/profile.conf",
                ".config/kitty/profile.conf",
                ".config/nvim/init.lua",
                ".config/nvim/lazyvim.json",
                *common_files,
                *desktop_files,
            ],
            "wsl": [
                ".bash_profile",
                ".bashrc",
                ".inputrc",
                ".config/git/os.gitconfig",
                ".config/shell/profile-env.sh",
                ".config/shell/profile.sh",
                ".config/tmux/profile.conf",
                ".config/nvim/init.lua",
                ".config/nvim/lazyvim.json",
                ".wsl/bin/open",
                ".wsl/bin/xdg-open",
                *common_files,
            ],
            "spark": [
                ".bash_profile",
                ".bashrc",
                ".inputrc",
                ".config/git/os.gitconfig",
                ".config/shell/profile-env.sh",
                ".config/nvim/init.lua",
                ".config/nvim/lazyvim.json",
                ".config/tmuxinator/dotfiles.yml",
                ".pam_environment",
                *common_files,
            ],
        }
        headless_profiles = {"wsl", "spark"}
        for profile, rel_paths in expected_files.items():
            target = self.base / f"home-{profile}"
            target.mkdir()
            # Dry-run must not mutate target
            self.run_profile_setup(profile, target, "--dry-run")
            self.assertEqual(list(target.iterdir()), [])
            # Apply
            self.run_profile_setup(profile, target)
            for rel in rel_paths:
                p = target / rel
                self.assertTrue(p.is_symlink(), f"{profile}: missing symlink {rel}")
            if profile in headless_profiles:
                for rel in desktop_files:
                    self.assertFalse((target / rel).exists(), f"{profile}: unexpected desktop file {rel}")
            # Shared directory must NOT be folded into a symlink so local.sh stays untracked
            shell_dir = target / ".config/shell"
            self.assertTrue(shell_dir.is_dir() and not shell_dir.is_symlink())
            # Repeat apply must be idempotent
            self.run_profile_setup(profile, target)

    def test_agent_homes_stay_real_directories_on_a_clean_home(self):
        target = self.base / "clean-agents"
        target.mkdir()
        self.run_profile_setup("macos", target, "--dry-run")
        self.assertEqual(list(target.iterdir()), [])
        for _ in range(2):
            self.run_profile_setup("macos", target)
            for name in (".agents", ".claude", ".gemini"):
                self.assertTrue((target / name).is_dir(), name)
                self.assertFalse((target / name).is_symlink(), name)
            self.assertTrue((target / ".claude/statusline-command.sh").is_symlink())

    def test_bob_path_on_macos_is_added(self):
        home = self.base / "bob-home"
        nvim_bin = home / "Library/Application Support/bob/nvim-bin"
        nvim_bin.mkdir(parents=True)
        env_sh = REPO_ROOT / "platform-configs/common/shell/.config/shell/env.sh"
        result = subprocess.run(["/bin/sh", "-c", '. "$1"; printf %s "$PATH"', "_", str(env_sh)],
                                env={"HOME": str(home), "PATH": "/usr/bin:/bin"},
                                text=True, capture_output=True, check=True)
        self.assertIn(str(nvim_bin), result.stdout.split(":"))

    def test_shell_syntax_and_runtime_smoke(self):
        # Syntax checks for bash and zsh files
        bash_files = [
            REPO_ROOT / "scripts/lib/detect.sh",
            REPO_ROOT / "scripts/lib/profiles.sh",
            REPO_ROOT / "scripts/setup.sh",
            REPO_ROOT / "platform-configs/common/shell/.config/shell/env.sh",
            REPO_ROOT / "platform-configs/common/shell/.config/shell/aliases.sh",
            REPO_ROOT / "platform-configs/common/shell/.config/shell/functions.sh",
            REPO_ROOT / "platform-configs/common/shell/.config/shell/fzf.sh",
            REPO_ROOT / "platform-configs/os/linux/shell/.bash_profile",
            REPO_ROOT / "platform-configs/os/linux/shell/.bashrc",
            REPO_ROOT / "platform-configs/profiles/macos/shell/.config/shell/profile-env.sh",
            REPO_ROOT / "platform-configs/profiles/macos/shell/.config/shell/profile.sh",
            REPO_ROOT / "platform-configs/profiles/linux-desktop/shell/.config/shell/profile-env.sh",
            REPO_ROOT / "platform-configs/profiles/linux-desktop/shell/.config/shell/profile.sh",
            REPO_ROOT / "platform-configs/profiles/wsl/shell/.config/shell/profile-env.sh",
            REPO_ROOT / "platform-configs/profiles/wsl/shell/.config/shell/profile.sh",
            REPO_ROOT / "platform-configs/profiles/spark/shell/.config/shell/profile-env.sh",
        ]
        for path in bash_files:
            res = subprocess.run(["/bin/bash", "-n", str(path)], text=True, capture_output=True)
            self.assertEqual(res.returncode, 0, f"bash -n failed for {path}: {res.stderr}")

        zsh_files = [
            REPO_ROOT / "platform-configs/os/macos/shell/.zshenv",
            REPO_ROOT / "platform-configs/os/macos/shell/.zshrc",
        ]
        for path in zsh_files:
            res = subprocess.run(["/bin/zsh", "-n", str(path)], text=True, capture_output=True)
            self.assertEqual(res.returncode, 0, f"zsh -n failed for {path}: {res.stderr}")

        # Runtime smoke test: macOS zsh in isolated HOME
        mac_home = self.base / "smoke-macos"
        mac_home.mkdir()
        self.run_profile_setup("macos", mac_home)
        mac_env = {"HOME": str(mac_home), "ZDOTDIR": str(mac_home), "PATH": "/usr/bin:/bin"}
        mac_res = subprocess.run(
            ["/bin/zsh", "-i", "-c", 'printf "%s|%s|%s\\n" "$EDITOR" "$BAT_THEME" "$(whence -w y)"'],
            env=mac_env,
            text=True,
            capture_output=True,
            check=True,
        )
        self.assertIn("nvim|Catppuccin Mocha|y: function", mac_res.stdout)

        # Runtime smoke test: Spark bash (non-interactive SSH env + interactive)
        spark_home = self.base / "smoke-spark"
        spark_home.mkdir()
        self.run_profile_setup("spark", spark_home)
        spark_env = {"HOME": str(spark_home), "PATH": "/usr/bin:/bin"}
        spark_res = subprocess.run(
            ["/bin/bash", "-i", "-c", 'printf "%s|%s|%s\\n" "$EDITOR" "$ISAAC_ROS_WS" "$(type -t y)"'],
            env=spark_env,
            text=True,
            capture_output=True,
            check=True,
        )
        self.assertIn(f"nvim|{spark_home}/workspaces/isaac_ros-dev/|function", spark_res.stdout)

    def test_core_module_profile_mode_uses_pure_zsh_without_omz(self):
        fake_home = self.base / "core-profile-macos"
        fake_home.mkdir()
        env = dict(
            os.environ,
            HOME=str(fake_home),
            DRY_RUN="1",
            USE_PROFILE_LAYOUT="1",
            OS_TYPE="macOS",
            PLATFORM="macos",
            TARGET_SHELL="zsh",
        )
        res = subprocess.run(
            ["/bin/bash", str(REPO_ROOT / "scripts/modules/core.sh")],
            env=env,
            text=True,
            capture_output=True,
        )
        self.assertEqual(res.returncode, 0, res.stdout + res.stderr)
        self.assertIn("brew install starship zsh-autosuggestions zsh-syntax-highlighting", res.stdout)
        self.assertNotIn("ohmyzsh", res.stdout)
        self.assertNotIn("powerlevel10k", res.stdout)

    def test_wsl_profile_open_converts_paths_and_keeps_urls(self):
        stubs = self.base / "wsl-stubs"
        stubs.mkdir()
        log = self.base / "wsl-opened"
        for name, body in (
            ("wslpath", 'echo "W:$2"'),
            ("explorer.exe", f'echo "$1" >> "{log}"; exit 1'),
        ):
            stub = stubs / name
            stub.write_text(f"#!/bin/sh\n{body}\n")
            stub.chmod(0o755)
        script = REPO_ROOT / "platform-configs/profiles/wsl/bin/.wsl/bin/open"
        env = dict(os.environ, PATH=f"{stubs}:{os.environ['PATH']}")
        for target in ("/tmp/a b", "https://example.test/?a=1&b=2"):
            subprocess.run(["sh", str(script), target], env=env, check=True)
        self.assertEqual(
            log.read_text().splitlines(),
            ["W:/tmp/a b", "https://example.test/?a=1&b=2"],
        )


if __name__ == "__main__":
    unittest.main()
