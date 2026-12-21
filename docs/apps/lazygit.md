# Lazygit (macOS 기본 키맵)

| 항목 | 기준 |
| :--- | :--- |
| 확인 버전 | 2026-12-21 `0.68.0` |
| 설정 원본 | `platform-configs/macos/lazygit/.config/lazygit/config.yml` |
| 적용 위치 | `~/.config/lazygit/config.yml` (Stow `lazygit` 패키지). `lazygit --print-config-dir`로 확인 |
| 저장소 설정 | `os.editPreset: nvim`만 지정. 키맵 재정의 없음 |
| 실행 | Git 저장소에서 `lazygit`, 또는 이 저장소의 Neovim에서 `<Space>lg` |

아래 키는 Prefix 없이 입력합니다. 대소문자를 구분하고, 같은 키도 패널에 따라 동작이 달라집니다.
기본값은 `lazygit --config`와 [v0.68.0 공식 키맵](https://github.com/jesseduffield/lazygit/blob/v0.68.0/docs/keybindings/Keybindings_en.md)을 대조했습니다.

## 이동 · 보기

| 키 | 동작 |
| :--- | :--- |
| `?` | 현재 키맵 메뉴 |
| `q` / `Ctrl+c`, `Esc` | 종료 / 취소·뒤로 |
| `j` / `k`, `↓` / `↑` | 아래 / 위 항목 |
| `h` / `l`, `Tab` / `Shift+Tab` | 이전 / 다음 패널 |
| `1`~`5`, `0` | 번호 패널 / 메인 diff에 포커스 |
| `[` / `]` | 이전 / 다음 탭 |
| `Enter` | 선택 항목 상세·diff 진입 |
| `/`, `n` / `N` | 현재 목록 검색·필터, 다음 / 이전 일치 항목 |
| `J` / `K` | 메인 diff 아래 / 위 스크롤 |
| `+` / `_` | 다음 / 이전 화면 크기 모드 |
| `Ctrl+r` | 최근 저장소 선택 |

## 파일 · 커밋 · 원격

| 패널 | 키 | 동작 |
| :--- | :--- | :--- |
| Files | `Space` / `a` | 선택 파일 / 전체 파일 스테이징 토글 |
| Files | `c` / `C` | 커밋 입력 / Git 편집기로 커밋 (`nvim`) |
| Files | `e` | 선택 파일을 편집기로 열기 |
| Files | `s` / `S` | 전체 변경 stash / stash 옵션 |
| Files | `d` / `D` | 변경 폐기 / reset 옵션 |
| Files | `f` | fetch |
| Branches | `Space` / `n` | 선택 브랜치 checkout / 새 브랜치 |
| Commits | `Enter` | 커밋의 파일 목록 |
| Commits | `r` / `s` / `f` | 메시지 변경 / squash / fixup |
| 전역 | `p` / `P` | pull / push |
| 전역 | `R` | 화면의 Git 상태 갱신 (fetch는 하지 않음) |

표는 기본 키의 의미를 정리한 것입니다. 실제 커밋·폐기·브랜치 전환·원격 조작은 이번 문서 작업에서 실행하지 않았습니다.

[앱 목록](README.md) · [Neovim 키맵](nvim.md)
