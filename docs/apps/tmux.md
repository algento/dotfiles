# tmux

- **원본 경로:** `platform-configs/macos/home/.tmux.conf`
- **적용 위치:** `~/.tmux.conf` (GNU Stow `home` 패키지)
- **플랫폼 차이:** DGX Spark([spark.md](../platforms/spark.md))도 같은 기반을 쓰되 `/bin/zsh` 고정과 `tmuxifier`를 제외합니다.

---

## 1. 주요 설정 요약

- **Prefix:** `Ctrl+s` (기본 `Ctrl+b` 대신 사용)
- **인덱스:** 창(`base-index`)과 패널(`pane-base-index`) 모두 `1`부터 시작, 삭제 시 자동 재정렬(`renumber-windows on`)
- **상태줄:** 상단 배치(`status-position top`), Catppuccin Mocha(`rounded`), 투명 배경(`bg=default`), 5초 갱신 — 왼쪽 세션명, 오른쪽 디렉터리·날짜시각·CPU·RAM
- **기타:** 마우스 켜짐(`mouse on`), 복사 모드 vi 키(`mode-keys vi`), `allow-passthrough on`(이미지 미리보기용), 기본 셸 `/bin/zsh`

---

## 2. 플러그인 (TPM)

| 플러그인 | 역할 |
| :--- | :--- |
| `tmux-plugins/tpm` | 플러그인 관리자 (`~/.tmux/plugins/tpm`) |
| `tmux-plugins/tmux-sensible` | 기본 편의 설정 |
| `christoomey/vim-tmux-navigator` | `Ctrl+h/j/k/l`로 Neovim 창과 tmux 패널을 끊김 없이 이동 |
| `catppuccin/tmux` | Catppuccin Mocha 상태줄 테마 |
| `tmux-plugins/tmux-cpu` | CPU·RAM 사용률 표시 |
| `jimeh/tmuxifier` | 세션 레이아웃 관리 |
| `tmux-plugins/tmux-resurrect` | 세션 수동 저장·복원 |
| `tmux-plugins/tmux-continuum` | 세션 자동 저장·복원 (`@continuum-restore 'on'`) |

---

## 3. 키맵

### 커스텀 키맵 (`.tmux.conf` 정의)

| 키 | 동작 |
| :--- | :--- |
| `Ctrl+s` | Prefix |
| `Ctrl+s` → `r` | `~/.tmux.conf` 즉시 다시 불러오기 |
| `Ctrl+s` → `h` / `j` / `k` / `l` | 좌 / 하 / 상 / 우 패널 선택 |
| `Ctrl+h` / `Ctrl+j` / `Ctrl+k` / `Ctrl+l` | Neovim 창 ↔ tmux 패널 연속 이동 (`vim-tmux-navigator`) |

### 자주 쓰는 기본 · TPM · Resurrect 키맵

| 키 | 동작 |
| :--- | :--- |
| `Ctrl+s` → `%` / `"` | 좌우 / 상하 패널 분할 |
| `Ctrl+s` → `z` | 현재 패널 확대/원복 (Zoom) |
| `Ctrl+s` → `c` / `n` / `p` / `1~9` | 새 창 / 다음 창 / 이전 창 / 번호 창 이동 |
| `Ctrl+s` → `[` | vi 복사 모드 진입 (`v` 선택, `y` 복사, `q` 종료) |
| `Ctrl+s` → `d` | 현재 세션 분리(Detach) |
| `Ctrl+s` → `I` / `U` | TPM 플러그인 설치 / 업데이트 |
| `Ctrl+s` → `Ctrl+s` / `Ctrl+r` | Resurrect 세션 수동 저장 / 복원 |

[앱 목록](README.md) · [macOS 플랫폼 안내](../platforms/macos.md)
