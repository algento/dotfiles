# AeroSpace (macOS 창 관리자)

- **원본 경로:** `platform-configs/macos/aerospace/.config/aerospace/aerospace.toml`
- **적용 위치:** `~/.config/aerospace/aerospace.toml` (GNU Stow `aerospace` 패키지)

---

## 1. 주요 설정 요약

- **시작 및 레이아웃:** 로그인 시 자동 시작, 기본 `tiles` 레이아웃(`auto` 방향), `accordion-padding = 20`, 창 간격 `inner/outer = 5px`
- **포커스·자동 분할:** 모니터 전환 시 마우스 중앙 이동, 새 창 감지 시 `split opposite` 자동 분할

---

## 2. 키맵 (`aerospace.toml`)

### Main 모드 (기본)

| 키 | 동작 |
| :--- | :--- |
| `Alt+t` / `Alt+o` / `Alt+v` | Ghostty / Obsidian / VS Code 바로 열기 |
| `Alt+h` / `j` / `k` / `l` | 좌 / 하 / 상 / 우 창으로 포커스 이동 |
| `Alt+Shift+h` / `j` / `k` / `l` | 현재 창을 좌 / 하 / 상 / 우로 이동 |
| `Alt+1` ~ `Alt+9` | 워크스페이스 1~9 전환 (아래 표 참조) |
| `Alt+Shift+1` ~ `Alt+Shift+9` | 현재 창을 워크스페이스 1~9로 이동 |
| `Alt+Tab` | 직전 워크스페이스와 번갈아 전환 |
| `Alt+Shift+Tab` | 현재 워크스페이스를 다음 모니터로 이동 |
| `Alt+/` / `Alt+,` | `tiles` / `accordion` 레이아웃 전환 |
| `Alt+Shift+f` | 현재 창 전체화면 토글 |
| `Alt+r` | **Resize 모드** 진입 |
| `Alt+Shift+;` | **Service 모드** 진입 |
| `Alt+Shift+r` | 설정 다시 불러오기 (`reload-config`) |

### Resize 모드 (`Alt+r` 진입, `Esc` 또는 `Enter` 종료)

| 키 | 동작 |
| :--- | :--- |
| `h` / `l` | 너비 `-50` / `+50` |
| `j` / `k` | 높이 `+50` / `-50` |
| `b` | 모든 창 크기 균등 맞춤 (`balance-sizes`) |

### Service 모드 (`Alt+Shift+;` 진입, 실행 후 Main 복귀)

| 키 | 동작 |
| :--- | :--- |
| `Esc` | 설정 리로드 후 Main 복귀 |
| `r` | 레이아웃 트리 초기화 (`flatten-workspace-tree`) |
| `f` | 플로팅 ↔ 타일링 전환 |
| `Backspace` | 현재 창 외 모든 창 닫기 |
| `Alt+Shift+h` / `j` / `k` / `l` | 인접 방향 컨테이너와 병합 (`join-with`) |

---

## 3. 워크스페이스 및 앱 자동 배치

| 번호 | 워크스페이스 | 자동 배치 앱 |
| :--- | :--- | :--- |
| `1` | `1.work` | (수동 배치) |
| `2` | `2.note` | Obsidian |
| `3` | `3.code` | (수동 배치) |
| `4` | `4.research` | Zotero, DEVONthink |
| `5` | `5.develop` | (수동 배치) |
| `6` | `6.book` | 리디북스, 밀리의 서재 |
| `7` | `7.prod` | TickTick, 캘린더, 미리 알림, Mail |
| `8` | `8.etc` | VMware Fusion |
| `9` | `9.media` | Brave, PikPak, Apple Music |

- **플로팅(Floating) 고정 앱:** Finder, 시스템 설정, 암호, 키체인, 활성 상태 보기, 메모, 사진, 미리보기, 계산기, App Store, Sublime Text, Lemon, Karabiner, Docker Desktop, 제목에 `test_`가 포함된 창

[앱 목록](README.md) · [macOS 플랫폼 안내](../platforms/macos.md)
