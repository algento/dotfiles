"""tmux 상태줄 gpu.sh가 플랫폼별 명령 출력을 해석하는지 가짜 명령으로 확인한다."""

import os
import subprocess
import tempfile
import unittest
from pathlib import Path

SCRIPT = Path(__file__).resolve().parents[2] / "platform-configs/common/tmux/.config/tmux/gpu.sh"


class TmuxGpuTest(unittest.TestCase):
    def run_linux(self, output):
        with tempfile.TemporaryDirectory() as tmp:
            for name, text in (("uname", "Linux"), ("nvidia-smi", output)):
                path = Path(tmp) / name
                path.write_text(f"#!/bin/sh\nprintf '%s\\n' '{text}'\n")
                path.chmod(0o755)
            env = {**os.environ, "PATH": f"{tmp}:{os.environ['PATH']}"}
            return subprocess.run(["sh", str(SCRIPT)], env=env, capture_output=True, text=True).stdout

    def test_first_nvidia_gpu(self):
        self.assertEqual(self.run_linux("37\n12"), "37%\n")

    def test_unavailable_value_is_hidden(self):
        self.assertEqual(self.run_linux("[N/A]"), "")


if __name__ == "__main__":
    unittest.main()
