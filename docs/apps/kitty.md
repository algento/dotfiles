# Kitty

- **원본 경로:** `platform-configs/desktop/kitty/.config/kitty/` (공용), `platform-configs/profiles/macos/kitty/.config/kitty/profile.conf` (macOS 전용)
- **적용 위치:** `~/.config/kitty/` (GNU Stow `kitty` 패키지)

---

## 1. 주요 설정 요약

- **실행:** macOS 기본 터미널. AeroSpace `⌥t`로 실행
- **폰트:** 14pt. macOS는 영문 `JetBrainsMono Nerd Font Mono`, 한글 `Noto Sans CJK KR`, 아이콘 `Dotfiles Icons`(`scripts/build-icon-font`로 만든 1.2배 글꼴). 그 외는 `JetBrainsMono Nerd Font`, 자간 보정 `cell_width 94%` (Ghostty의 `-6%`와 동일)
- **테마·창:** Catppuccin Mocha(`current-theme.conf`), 초기 크기 `120x30`, 패딩 `10 6`, 배경 투명도 `0.98` + 블러 `20`, 닫기 확인 없음
- **레이아웃·탭:** `enabled_layouts splits,stack`, 창 위쪽의 Powerline slanted 탭 바(제목 `프로그램|폴더`, 오른쪽에 CPU·GPU·메모리·시간, `tab_bar.py`), 비활성 패널 투명도 `0.8`
- **셸·클립보드:** `/bin/zsh`, `shell_integration enabled no-title`, 클립보드 쓰기 허용

---

## 2. 키맵 (`kitty.conf`)

| 키 | 동작 |
| :--- | :--- |
| `Ctrl+Shift+n` | 새 OS 창 열기 |
| `Ctrl+Shift+h` / `j` / `k` / `l` | 좌 / 하 / 상 / 우 인접 패널로 이동 |
| `Ctrl+s` → `h` / `l` | 좌우 분할 (`vsplit`) |
| `Ctrl+s` → `j` / `k` | 상하 분할 (`hsplit`) |
| `Ctrl+s` → `f` | 현재 패널 확대 토글 (`toggle_layout stack`) |
| `Ctrl+s` → `n` / `p` | 다음 탭 / 이전 탭 |
| `Cmd+r` | `kitty.conf` 설정 다시 불러오기 |
| `Cmd+Ctrl+h` / `l` | 패널 너비 줄이기 / 늘이기 (`10`) |
| `Cmd+Ctrl+j` / `k` | 패널 높이 줄이기 / 늘이기 (`10`) |

> **참고:** Kitty의 분할·탭 키맵은 [Ghostty](ghostty.md)와 동일하게 맞춰 두었습니다. 다만 Kitty는 분할 방향을 `vsplit`/`hsplit`만 고를 수 있어 Ghostty처럼 4방향 위치 지정은 지원하지 않습니다.

[앱 목록](README.md) · [macOS 플랫폼 안내](../platforms/macos.md)
