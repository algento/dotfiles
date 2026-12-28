# Herdr TUI (macOS 기본 키맵)

| 항목 | 기준 |
| :--- | :--- |
| 대상 | 터미널의 `herdr` TUI. 별도 GUI 앱의 키맵은 포함하지 않음 |
| 확인 버전 | 2026-12-21 `herdr 0.9.5` |
| 설정 위치 | `~/.config/herdr/config.toml` ([저장소 원본](../../platform-configs/macos/herdr/.config/herdr/config.toml), Stow 연결) |
| 확인 방법 | 설치된 `herdr --default-config`의 `[keys]`, 로컬 설정의 키 재정의 없음 확인 |
| 기본 Prefix | `Ctrl+b`. 아래 `→`는 Prefix를 누르고 놓은 뒤 다음 키 입력 |

## 기본 키맵

| 키 | 동작 |
| :--- | :--- |
| `Ctrl+b` → `?` / `s` | 도움말 / 설정 |
| `Ctrl+b` → `q` | 세션 분리 |
| `Ctrl+b` → `Shift+r` | 설정 다시 불러오기 |
| `Ctrl+b` → `w` / `g` | 워크스페이스 선택 / Goto |
| `Ctrl+b` → `Shift+n` / `Shift+g` | 워크스페이스 / Git worktree 생성 |
| `Ctrl+b` → `Shift+w` / `Shift+d` | 워크스페이스 이름 변경 / 닫기 |
| `Ctrl+b` → `c` | 새 탭 |
| `Ctrl+b` → `p` / `n` / `1`~`9` | 이전 / 다음 / 번호 탭 |
| `Ctrl+b` → `Shift+t` / `Shift+x` | 탭 이름 변경 / 닫기 |
| `Ctrl+b` → `v` / `-` | 좌우 / 상하 분할 |
| `Ctrl+b` → `h` / `j` / `k` / `l` | 왼쪽 / 아래 / 위 / 오른쪽 패널 |
| `Ctrl+b` → `Tab` / `Shift+Tab` | 다음 / 이전 패널 |
| `Ctrl+b` → `x` / `z` | 패널 닫기 / 확대 전환 |
| `Ctrl+b` → `r` | 크기 조절 모드 전환 |
| `Ctrl+b` → `Shift+p` / `e` | 패널 이름 변경 / 스크롤 기록을 편집기로 열기 |
| `Ctrl+b` → `b` / `o` | 사이드바 토글 / 알림 대상 열기 |

Navigate 모드에서는 `↑` / `↓`가 워크스페이스, `h/j/k/l`이 패널 이동에 쓰입니다.
이 모드의 키는 일반 동작 바인딩보다 우선합니다. 터미널 입력 모드와 구분해 사용합니다.

## 확인 범위

실행 중인 세션·에이전트를 조작하지 않고 버전과 설정 선언만 확인했습니다.
업데이트 뒤에는 `herdr --default-config`와 도움말을 다시 확인합니다.
문법과 모드 설명은 [공식 설정 문서](https://herdr.dev/tui/docs/configuration/)를 참고하되,
위 표는 설치된 `0.9.5`의 출력 기준입니다.

[앱 목록](README.md) · [tmux 키맵](tmux.md)
