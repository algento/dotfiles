# tmux

- **원본 경로:** `platform-configs/macos/home/.tmux.conf`
- **적용 위치:** `~/.tmux.conf` (GNU Stow `home` 패키지)
- **플랫폼 차이:** DGX Spark([spark.md](../platforms/spark.md))도 같은 기반을 쓰되 `/bin/zsh` 고정과 `tmuxifier`를 제외합니다.
- **범위:** macOS 설정 기준. 2026-12-21 설치 버전 `3.8a`; 기본 키맵과 저장소 재정의를 구분합니다.

---

## 1. 주요 설정 요약

- **Prefix:** `Ctrl+s` (기본 `Ctrl+b` 대신 사용)
- **인덱스:** 창(`base-index`)과 패널(`pane-base-index`) 모두 `1`부터 시작, 삭제 시 자동 재정렬(`renumber-windows on`)
- **상태줄:** 상단 배치(`status-position top`), Catppuccin Mocha(`rounded`), 투명 배경(`bg=default`), 5초 갱신 — 왼쪽 세션명, 오른쪽 디렉터리·날짜시각·CPU·GPU·RAM (GPU는 `~/.config/tmux/gpu.sh`, 값을 읽을 수 있는 장비만)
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

아래 `Prefix`는 앱 기본값이 `Ctrl+b`이고, 이 저장소의 macOS 설정에서는 `Ctrl+s`입니다.
TPM·Resurrect 키는 해당 플러그인이 설치·로드되어야 동작합니다.

| 키 | 동작 |
| :--- | :--- |
| `Ctrl+s` → `%` / `"` | 좌우 / 상하 패널 분할 |
| `Ctrl+s` → `z` | 현재 패널 확대/원복 (Zoom) |
| `Ctrl+s` → `c` / `n` / `p` / `1~9` | 새 창 / 다음 창 / 이전 창 / 번호 창 이동 |
| `Ctrl+s` → `[` | vi 복사 모드 진입 (선택·복사는 아래 표 참고) |
| `Ctrl+s` → `d` | 현재 세션 분리(Detach) |
| `Ctrl+s` → `I` / `U` | TPM 플러그인 설치 / 업데이트 |
| `Ctrl+s` → `Ctrl+s` / `Ctrl+r` | Resurrect 세션 수동 저장 / 복원 |

### 추가 기본 키맵 (표의 Prefix는 macOS에서 `Ctrl+s`)

| 키 | 동작 |
| :--- | :--- |
| `Prefix` → `?` | 현재 키맵 목록 |
| `Prefix` → `s` / `w` | 세션 / 창 선택 트리 |
| `Prefix` → `$` / `,` | 세션 / 창 이름 변경 |
| `Prefix` → `o` / `;` | 다음 / 직전 패널 이동 |
| `Prefix` → `q` → 숫자 | 패널 번호를 표시하고 해당 패널 선택 |
| `Prefix` → `Space` | 다음 패널 배치 |
| `Prefix` → `Ctrl+방향키` | 패널 크기 조절 |
| `Prefix` → `]` / `=` | 최근 복사 버퍼 붙여넣기 / 버퍼 선택 |
| `Prefix` → `:` | tmux 명령 입력 |
| `Prefix` → `x` / `&` | 패널 / 창 종료 확인 |

### vi 복사 모드 기본 키맵

`mode-keys vi`만으로 Vim의 `v` 선택·`y` 복사 키가 생기지는 않습니다.
2026-12-21 실행 중인 서버의 `tmux list-keys -T copy-mode-vi`와 대조했습니다.

| 키 (복사 모드 안에서 Prefix 없이) | 동작 |
| :--- | :--- |
| `h` / `j` / `k` / `l` | 커서 이동 |
| `Space` | 선택 시작 |
| `Enter` | 선택 복사 후 복사 모드 종료 |
| `v` / `V` | 사각형 선택 전환 / 줄 선택 |
| `/` / `?`, `n` / `N` | 앞으로 / 뒤로 검색, 검색 반복 / 역방향 반복 |
| `g` / `G` | 스크롤 기록 처음 / 끝 |
| `q` / `Esc` | 복사 모드 종료 / 선택 해제 |

기본 동작의 출처는 [tmux 매뉴얼](https://man.openbsd.org/tmux.1)입니다.
Prefix와 사용자 키맵은 `.tmux.conf`로 대조했고, 모든 키를 실제 클라이언트에서 눌러 시험하지는 않았습니다.

[앱 목록](README.md) · [macOS 플랫폼 안내](../platforms/macos.md)
