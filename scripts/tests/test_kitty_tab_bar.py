"""kitty 탭 막대 상태 표시(tab_bar.py)의 값 해석과 폭 처리를 kitty 없이 확인한다."""

import importlib.util
import sys
import types
import unittest
from pathlib import Path
from unittest import mock

SOURCE = Path(__file__).resolve().parents[2] / "platform-configs/desktop/kitty/.config/kitty/tab_bar.py"


def load():
    kitty = types.ModuleType("kitty")
    fast = types.ModuleType("kitty.fast_data_types")
    fast.add_timer = fast.get_boss = fast.remove_timer = mock.Mock()
    bar = types.ModuleType("kitty.tab_bar")
    bar.as_rgb = lambda x: x
    bar.draw_tab_with_powerline = mock.Mock()
    kitty.tab_bar = bar
    mods = {"kitty": kitty, "kitty.fast_data_types": fast, "kitty.tab_bar": bar}
    with mock.patch.dict(sys.modules, mods), mock.patch.object(sys, "dont_write_bytecode", True):
        spec = importlib.util.spec_from_file_location("dotfiles_tab_bar", SOURCE)
        module = importlib.util.module_from_spec(spec)
        spec.loader.exec_module(module)
    return module


class Screen:
    def __init__(self, columns, x):
        self.columns, self.text = columns, ""
        self.cursor = types.SimpleNamespace(x=x, fg=0, bg=0, bold=False, italic=False)

    def draw(self, text):
        self.text += text
        self.cursor.x += len(text)


class KittyTabBarTest(unittest.TestCase):
    def setUp(self):
        self.bar = load()

    def test_macos_values(self):
        self.assertEqual(self.bar.parse_ps_cpu(" 50.0\n 30.0\n", 4), 20)
        self.assertEqual(self.bar.parse_ioreg_gpu('{"Device Utilization %"=45,"x"=1}'), 45)
        self.assertIsNone(self.bar.parse_ioreg_gpu(""))
        text = (
            "Mach Virtual Memory Statistics: (page size of 10 bytes)\n"
            "Pages wired down:   20.\nPages purgeable:   10.\n"
            "Anonymous pages:    30.\nPages occupied by compressor:   10.\n"
        )
        self.assertEqual(self.bar.parse_vm_stat(text, 1000), 50)

    def test_linux_values(self):
        self.assertEqual(self.bar.parse_proc_stat("cpu  10 0 10 70 10 0 0 0 0 0\ncpu0 1\n"), (100, 80))
        self.assertAlmostEqual(self.bar.parse_meminfo("MemTotal: 100 kB\nMemAvailable: 40 kB\n"), 60)
        self.assertEqual(self.bar.parse_nvidia_smi("37\n12\n"), 37)
        self.assertIsNone(self.bar.parse_nvidia_smi("[N/A]\n"))

    def test_short_title(self):
        title = lambda exe, cwd: self.bar.short_title("긴 제목", exe, cwd, "/Users/me")
        self.assertEqual(title("-zsh", "/Users/me/src/dotfiles"), "zsh|dotfiles")
        self.assertEqual(title("zsh", "/Users/me"), "zsh|~")
        self.assertEqual(title("/bin/bash", "/"), "bash|/")
        self.assertEqual(title("/opt/bin/nvim", "/Users/me/src"), "nvim|src")
        self.assertEqual(title("", ""), "긴 제목")

    def test_status_fits_width(self):
        self.bar._values.update(cpu=3, gpu=None, ram=55)
        draw_data = types.SimpleNamespace(default_bg=0)
        wide = Screen(80, 10)
        self.bar._draw_status(draw_data, wide)
        self.assertEqual(wide.cursor.x, 80)
        self.assertIn(" 3%", wide.text)
        self.assertNotIn("\U000f08ae", wide.text)
        narrow = Screen(30, 15)
        self.bar._draw_status(draw_data, narrow)
        self.assertEqual(narrow.cursor.x, 30)
        self.assertNotIn(" 3%", narrow.text)
        full = Screen(20, 18)
        self.bar._draw_status(draw_data, full)
        self.assertEqual(full.text, "")


if __name__ == "__main__":
    unittest.main()
