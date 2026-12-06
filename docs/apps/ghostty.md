# Ghostty

- **원본 경로:** `platform-configs/macos/ghostty/.config/ghostty/config`
- **적용 위치:** `~/.config/ghostty/config` (GNU Stow `ghostty` 패키지)

---

## 1. 주요 설정 요약

- **폰트:** `JetBrainsMono Nerd Font` + `Noto Sans CJK KR` 14pt, `adjust-cell-width = -6%`, 합자(`calt`, `liga`, `dlig`) 활성
- **테마·창:** Catppuccin Mocha, `display-p3` 색공간, 초기 크기 `120x30`, 패딩 `10x6`, 배경 투명도 `0.98` + 블러, 비활성 분할 투명도 `0.8`, macOS 타이틀바 `tabs`
- **셸·클립보드:** `zsh` 셸 통합(`cursor`, `sudo`, `no-title`), 닫기 확인 없음, `clipboard-read = allow`, 붙여넣기 보호 해제

---

## 2. 키맵 (`config`)

| 키 | 동작 |
| :--- | :--- |
| `Ctrl+Shift+n` | 새 창 열기 (`new_window`) |
| `Ctrl+Shift+h` / `j` / `k` / `l` | 좌 / 하 / 상 / 우 분할 패널로 이동 |
| `Ctrl+s` → `h` / `j` / `k` / `l` | 좌 / 하 / 상 / 우 방향으로 새 분할 생성 |
| `Ctrl+s` → `f` | 현재 분할 확대 토글 (`toggle_split_zoom`) |
| `Ctrl+s` → `n` / `p` | 다음 탭 / 이전 탭 |
| `Cmd+r` | 설정 다시 불러오기 (`reload_config`) |
| `Cmd+Ctrl+h` / `j` / `k` / `l` | 좌 / 하 / 상 / 우 방향으로 분할 크기 조절 (`10`) |
| `Cmd+Shift+i` | Ghostty Inspector 토글 |

[앱 목록](README.md) · [macOS 플랫폼 안내](../platforms/macos.md)
