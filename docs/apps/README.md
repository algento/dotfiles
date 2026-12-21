# 앱별 설정 · 키맵 가이드

자주 쓰는 에디터, 터미널, 멀티플렉서, 파일 관리자, 창 관리자의 설정과 단축키를 모아 둔 문서입니다.
**이 목록은 macOS 기준**입니다. 저장소의 커스텀 설정은 `platform-configs/macos/` 원본과 대조하며,
앱 기본 키맵은 각 문서에 버전·출처·확인 범위를 구분해 적습니다. 다른 플랫폼은 해당 플랫폼 문서를 따릅니다.

## 앱 목록

| 앱 | 원본 경로 (`platform-configs/macos/` 기준) | 주요 내용 |
| :--- | :--- | :--- |
| [Neovim](nvim.md) | `nvim/.config/nvim/` | Neovim 0.12 네이티브 LSP, C/C++·Rust·Python 스택, 전체 커스텀 키맵 |
| [tmux](tmux.md) | `home/.tmux.conf` | `C-s` prefix, vi 키, `vim-tmux-navigator` 연동, Catppuccin 상태줄, TPM 플러그인 |
| [Herdr](herdr.md) | 저장소 관리 원본 없음 | TUI 기본 Prefix `Ctrl+b`, 워크스페이스·탭·패널 키맵 |
| [Lazygit](lazygit.md) | `lazygit/.config/lazygit/config.yml` | 기본 이동·스테이징·커밋·브랜치·원격 키맵, Neovim 편집기 지정 |
| [Lazydocker](lazydocker.md) | `lazydocker/.config/lazydocker/config.yml` | 기본 패널 이동·로그·컨테이너·Compose 조작 키맵 |
| [Yazi](yazi.md) | `yazi/.config/yazi/` | `smart-enter`·`bookmarks`·`compress` 플러그인, 커스텀 키맵, 파일 opener |
| [Kitty](kitty.md) | `kitty/.config/kitty/kitty.conf` | Catppuccin Mocha, `splits`/`stack` 레이아웃, 창·탭·리사이즈 키맵 |
| [Ghostty](ghostty.md) | `ghostty/.config/ghostty/config` | Catppuccin Mocha, 4방향 분할, Kitty와 통일된 키맵 체계, Inspector |
| [AeroSpace](aerospace.md) | `aerospace/.config/aerospace/aerospace.toml` | `Alt` 기반 타일링 창 관리, 1~9 워크스페이스, 앱 자동 배치·플로팅 규칙 |

## 계층별 단축키 체계 요약

여러 도구를 동시에 쓸 때 키가 겹치지 않도록 계층마다 수식키를 나누어 씁니다.

| 계층 | 앱 | 기본 수식키 / Prefix |
| :--- | :--- | :--- |
| 창 관리 (OS) | AeroSpace | `Alt + h/j/k/l`, `Alt + 1~9`, `Alt + Shift + ...` |
| 터미널 에뮬레이터 | Ghostty · Kitty | `Ctrl + Shift + h/j/k/l` (분할 이동), `Ctrl + s > ...` (분할·탭), `Cmd + Ctrl + h/j/k/l` (리사이즈) |
| 멀티플렉서 | tmux | `Ctrl + s` (Prefix), `Ctrl + h/j/k/l` (Neovim 연동 이동) |
| 에이전트 워크스페이스 | Herdr TUI | `Ctrl + b` (기본 Prefix) |
| 에디터 | Neovim | `<Space>` (Leader), `\` (LocalLeader) |

> **참고:** Ghostty·Kitty의 `Ctrl+s > ...` 분할 키와 tmux Prefix `Ctrl+s`는 같은 키를 씁니다. tmux를 쓰는 세션에서는 tmux 쪽 분할·탭을 주로 사용하고, 터미널 자체 분할은 tmux 밖에서 쓰는 패턴입니다.

키 표의 `→`는 앞 키를 놓은 뒤 다음 키를 누른다는 뜻입니다. 대문자는 `Shift`를 포함합니다.
Lazygit·Lazydocker 키는 해당 앱에 포커스가 있을 때 Prefix 없이 누릅니다.

[문서 안내](../README.md) · [macOS 플랫폼 안내](../platforms/macos.md)
