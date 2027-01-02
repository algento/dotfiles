"""탭 제목을 짧게 줄이고, 탭 막대 오른쪽에 CPU·GPU·메모리·시간을 표시한다 (macOS, Linux).

탭은 kitty 기본 powerline 모양으로 그린다. 외부 명령은 기다리지 않고 띄운 뒤
다음 타이머에서 결과를 읽으므로 느려도 kitty 화면은 멈추지 않는다. 구할 수 없는 값은 표시하지 않는다.
"""

import os
import re
import subprocess
import sys
import time

import kitty.tab_bar as kitty_tab_bar
from kitty.fast_data_types import add_timer, get_boss, remove_timer
from kitty.tab_bar import as_rgb, draw_tab_with_powerline

INTERVAL = 5.0
# 전체 출력은 파이프 버퍼를 채울 만큼 커질 수 있어 필요한 값만 남긴다
IOREG_GPU = (
    "/usr/sbin/ioreg -r -d 1 -c IOAccelerator"
    " | /usr/bin/grep -o '\"Device Utilization %\"=[0-9]*'"
)
# Catppuccin Mocha
FLAMINGO, TEAL, BLUE, LAVENDER = 0xF2CDCD, 0x94E2D5, 0x89B4FA, 0xB4BEFE
# (이름, Nerd Font 기호, 글자색)
SEGMENTS = (
    ("cpu", "\uf4bc", FLAMINGO),
    ("gpu", "\U000f08ae", TEAL),
    ("ram", "\uefc5", BLUE),
)

_values = {}
_running = {}  # 이름: (프로세스, 시작 시각)
_previous_cpu = None


def parse_ps_cpu(text, cores):
    return sum(float(x) for x in text.split()) / cores


def parse_ioreg_gpu(text):
    m = re.search(r'"Device Utilization %"=(\d+)', text)
    return float(m[1]) if m else None


def parse_vm_stat(text, total_bytes):
    page = int(re.search(r"page size of (\d+)", text)[1])
    pages = {k: int(v) for k, v in re.findall(r"^(.+?):\s+(\d+)\.", text, re.M)}
    used = (
        pages["Anonymous pages"] - pages["Pages purgeable"]
        + pages["Pages wired down"] + pages["Pages occupied by compressor"]
    )
    return 100 * used * page / total_bytes


def parse_proc_stat(text):
    """(전체 시간, 유휴 시간)"""
    t = [int(x) for x in text.splitlines()[0].split()[1:9]]
    return sum(t), t[3] + t[4]


def parse_meminfo(text):
    m = dict(re.findall(r"^(\w+):\s+(\d+)", text, re.M))
    return 100 * (1 - int(m["MemAvailable"]) / int(m["MemTotal"]))


def parse_nvidia_smi(text):
    m = re.match(r"\s*(\d+)", text)
    return float(m[1]) if m else None


def _read(path):
    with open(path) as f:
        return f.read()


def _linux_cpu():
    global _previous_cpu
    now, before = parse_proc_stat(_read("/proc/stat")), _previous_cpu
    _previous_cpu = now
    if before is None or now[0] <= before[0]:
        return None
    return 100 * (1 - (now[1] - before[1]) / (now[0] - before[0]))


def _commands():
    """이름: (명령, 출력 해석 함수)"""
    if sys.platform == "darwin":
        total = os.sysconf("SC_PHYS_PAGES") * os.sysconf("SC_PAGE_SIZE")
        return {
            "cpu": (("/bin/ps", "-A", "-o", "%cpu="), lambda t: parse_ps_cpu(t, os.cpu_count())),
            "gpu": (("/bin/sh", "-c", IOREG_GPU), parse_ioreg_gpu),
            "ram": (("/usr/bin/vm_stat",), lambda t: parse_vm_stat(t, total)),
        }
    return {
        "gpu": (
            ("nvidia-smi", "--query-gpu=utilization.gpu", "--format=csv,noheader,nounits"),
            parse_nvidia_smi,
        ),
    }


def _set(name, read):
    try:
        _values[name] = read()
    except Exception:  # 명령이 없거나 형식이 다르면 그 항목만 숨긴다
        _values[name] = None


def _start_collecting():
    if sys.platform != "darwin":
        _set("cpu", _linux_cpu)
        _set("ram", lambda: parse_meminfo(_read("/proc/meminfo")))
    for name, (cmd, _) in _commands().items():
        if name in _running:
            continue
        try:
            proc = subprocess.Popen(
                cmd, stdin=subprocess.DEVNULL, stdout=subprocess.PIPE,
                stderr=subprocess.DEVNULL, text=True,
            )
        except OSError:
            continue
        _running[name] = (proc, time.monotonic())


def _finish_collecting():
    commands = _commands()
    for name, (proc, started) in list(_running.items()):
        if proc.poll() is None:
            if time.monotonic() - started > 4 * INTERVAL:
                proc.kill()  # 다음 확인 때 정리된다
            continue
        del _running[name]
        with proc.stdout:
            _set(name, lambda: commands[name][1](proc.stdout.read()))


def _tick(_timer_id=None):
    _finish_collecting()
    _start_collecting()
    add_timer(_redraw, 0.5, False)


def _redraw(_timer_id=None):
    _finish_collecting()
    boss = get_boss()
    if boss is not None:
        for tm in boss.all_tab_managers:
            tm.mark_tab_bar_dirty()


def _start_timer():
    # 설정을 다시 읽으면 이 파일도 새로 실행되므로 이전 타이머를 지운다
    old = getattr(kitty_tab_bar, "_dotfiles_status", None)
    if old is not None and old[0] is _values:
        return
    if old is not None:
        remove_timer(old[1])
    kitty_tab_bar._dotfiles_status = (_values, add_timer(_tick, INTERVAL, True))
    _tick()


def status_cells():
    cells = [
        (f"{icon} {_values[name]:.0f}%  ", color)
        for name, icon, color in SEGMENTS
        if _values.get(name) is not None
    ]
    cells.append((time.strftime("\uf43a %H:%M "), LAVENDER))
    return cells


def _draw_status(draw_data, screen):
    cells = status_cells()
    # 좁은 창에서는 왼쪽 항목부터 빼고, 시간도 안 들어가면 그리지 않는다
    while cells and sum(len(t) for t, _ in cells) + 1 > screen.columns - screen.cursor.x:
        cells.pop(0)
    if not cells:
        return
    screen.cursor.bold = screen.cursor.italic = False
    screen.cursor.bg = as_rgb(int(draw_data.default_bg))
    screen.cursor.fg = 0
    gap = screen.columns - screen.cursor.x - sum(len(t) for t, _ in cells)
    screen.draw(" " * gap)
    for text, color in cells:
        screen.cursor.fg = as_rgb(color)
        screen.draw(text)


def short_title(title, exe, cwd, home):
    """프로그램|폴더 이름. 실행 중인 프로그램이 없으면 셸 이름이 프로그램 자리에 온다."""
    exe = os.path.basename(exe or "").lstrip("-")
    cwd = (cwd or "").rstrip("/") or cwd
    folder = "~" if cwd == home else os.path.basename(cwd or "") or cwd
    return "|".join(x for x in (exe, folder) if x) or title


def draw_title(data):
    """tab_title_template의 {custom}"""
    tab = data["tab"]
    boss = get_boss()
    real = boss.tab_for_id(tab.tab_id) if boss is not None else None
    if real is not None and real.name:  # 직접 붙인 탭 이름은 그대로 둔다
        return real.name
    return short_title(data["title"], tab.active_exe, tab.active_wd, os.path.expanduser("~"))


def draw_tab(draw_data, screen, tab, before, max_tab_length, index, is_last, extra_data):
    end = draw_tab_with_powerline(
        draw_data, screen, tab, before, max_tab_length, index, is_last, extra_data
    )
    if is_last and not extra_data.for_layout:
        _start_timer()
        _draw_status(draw_data, screen)
    return end
