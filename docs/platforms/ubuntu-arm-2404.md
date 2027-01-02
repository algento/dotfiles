# Ubuntu

`ubuntu-arm-2404`는 기존 설정 모음의 이름입니다. Ubuntu 24.04·26.04는 amd64·arm64에서
이 경로를 공유합니다. apt, Snap, Homebrew, uv가 각 장비의 아키텍처에 맞는 패키지를 선택합니다.

## Platform config

| 설정 | 원본 | 적용 위치·방법 |
| :--- | :--- | :--- |
| 셸·Git·tmux | `platform-configs/ubuntu-arm-2404/home/` | Stow로 홈에 연결합니다. zsh는 Mac과 같은 Powerlevel10k 설정을 공유하고 Bash는 ble.sh·Starship을 사용합니다. GitHub의 Git 인증 헬퍼는 PATH의 `gh`를 사용합니다. |
| Neovim·Yazi·Lazygit | `platform-configs/ubuntu-arm-2404/`의 각 패키지 | `~/.config/`에 Stow로 연결합니다. Neovim은 apt의 clangd와 rustup의 rust-analyzer를 사용할 수 있습니다. |
| 터미널 | `kitty/`·`ghostty/`의 사용자 설정 | `~/.config/`에 Stow로 연결합니다. 두 터미널 설정을 보관하며, 데스크톱 bootstrap은 버전에 맞는 터미널을 설치합니다. |
| GNOME과 한글 입력 | [gnome-settings.py](../../scripts/ubuntu/gnome-settings.py) | 로그인한 사용자에게 한글 입력 소스, 창 단축키, 앱 실행 키 및 워크스페이스를 설정합니다. |
| VS Code | [settings.json](../../app-configs/vscode/settings.json) 및 [공유 확장 목록](../../platform-configs/macos/home/Brewfile.vscode) | zsh를 선택했고 사용자 설정 파일이 없으면 `${XDG_CONFIG_HOME:-$HOME/.config}/Code/User/settings.json`에 복사합니다. Bash에서는 VS Code의 자동 프로필 선택을 사용합니다. |
| Obsidian | [CSS 스니펫](../../app-configs/obsidian/snippets/) | 기존 vault의 `.obsidian/snippets/`에 없는 파일만 복사합니다. 기본 vault는 `~/Github/docs/obsidian-sync`이며 실행할 때 `OBSIDIAN_VAULT=/경로`로 지정할 수 있습니다. 복사 후 Obsidian의 테마 설정에서 원하는 스니펫을 활성화합니다. |

### GNOME 단축키

| 기능 | 키 |
| :--- | :--- |
| 포커스 / 창 위치 이동 | `Alt+h/j/k/l` / `Alt+Shift+h/j/k/l` |
| Forge 스택 / O-Tiling 탭 스택 전환 | `Alt+,` |
| 번호별 워크스페이스 전환 / 창 보내기 | `Alt+1…5` / `Alt+Shift+1…5` |
| 터미널 / Obsidian / VS Code 열기 | `Alt+t` / `Alt+o` / `Alt+v` |

워크스페이스는 고정 방식으로 전환하고 개수를 최소 5개로 지정합니다. 이름이 비어 있는 앞 5개에
`work`, `note`, `code`, `research`, `develop`을 설정합니다. 기존 한글·영문 입력 소스와
단축키 별칭을 유지하며, 같은 키를 쓰는 사용자 지정 앱 실행 단축키가 있으면 기존 항목을 우선합니다.

## Install

| 설치 대상 | 24.04 Desktop | 26.04 Desktop |
| :--- | :--- | :--- |
| 창 관리 | [Forge](https://extensions.gnome.org/extension/4481/forge/) | [O-Tiling](https://extensions.gnome.org/extension/9875/o-tiling/) |
| 터미널 | [Homebrew Kitty cask](https://formulae.brew.sh/cask/kitty) | Ubuntu apt의 [Ghostty](https://discourse.ubuntu.com/t/ghostty-comes-to-ubuntu/80740) |
| 한글·클립보드·글꼴 | `ibus-hangul`, `wl-clipboard`, Noto CJK, Fira Code, JetBrainsMono Nerd Font | 동일 |
| 개발 기반 | apt로 Git·tmux·Stow·clangd·CMake·Ninja 등 설치. Linuxbrew로 bob·herdr·Yazi·fzf·ripgrep·Codex CLI·Claude Code 등 설치. bob으로 Neovim 0.12.0 선택 | 동일 |
| 언어 런타임 | uv 관리 Python 3.11.15. Rust stable, `rust-analyzer`, `rust-src` | 동일 |
| 데스크톱 앱 | VS Code·Obsidian Snap, Linuxbrew의 Zotero cask | 동일 |

GNOME에 로그인한 일반 사용자로 설치 계획을 확인한 뒤 해당 버전을 실행합니다.

```bash
bash scripts/ubuntu/install-24.04.sh --dry-run
bash scripts/ubuntu/install-24.04.sh --shell zsh

bash scripts/ubuntu/install-26.04.sh --dry-run
bash scripts/ubuntu/install-26.04.sh --shell zsh
```

Ubuntu 24.04 데스크톱을 설치하거나 다시 적용하면 Homebrew가 패키지 목록을 갱신한 뒤
공식 Kitty cask를 설치하거나 갱신합니다. 앱 목록과 `Alt+t`는 Homebrew 실행 경로를 사용합니다.
이전에 dotfiles가 만든 Kitty 링크도 이 경로로 옮깁니다.

기존 설치를 Homebrew로 전환하려면 일반 사용자로 실행합니다.

```bash
DRY_RUN=1 bash scripts/modules/terminals.sh kitty-brew
bash scripts/modules/terminals.sh kitty-brew
/usr/bin/python3 scripts/ubuntu/gnome-settings.py 24.04
```

전환 뒤 Kitty만 갱신하려면 `brew update && brew upgrade --cask kitty`를 실행합니다.

새 타일링 확장을 설치할 때는 GNOME 대화상자에서 **설치**를 선택합니다. 스크립트는
`/etc/skel/.bashrc`와 일치하는 기본 홈 파일을 비교·백업한 뒤 Stow로 연결합니다. 사용자가 수정한
홈 파일과 충돌하면 Stow가 중단되므로 내용을 비교하고 백업한 뒤 다시 실행합니다.
로그인 셸을 변경했다면 로그아웃 후 다시 로그인합니다.

Linuxbrew에서 설치할 항목은 [Ubuntu CLI Brewfile](../../platform-configs/ubuntu-arm-2404/home/.Brewfile)과
[데스크톱 Brewfile](../../platform-configs/ubuntu-arm-2404/Brewfile.desktop)에서 줄 앞에 `#`을 붙여 조절합니다.
기존 설치에서 확장만 추가하려면 `bash scripts/install.sh --tiling`을 실행합니다.
설치한 확장에 데스크톱 단축키 설정만 다시 적용하려면 GNOME 사용자 세션에서
`/usr/bin/python3 scripts/ubuntu/gnome-settings.py 24.04` 또는 `26.04`를 지정해 실행합니다.

서버나 WSL에서는 공통 bootstrap을 사용합니다. 공통 `--python` 옵션은 기존 방식대로 pyenv의
Python 3.11.11과 uv를 설치합니다. DGX Spark는 [전용 구성](spark.md#bootstrap)을 따릅니다.

```bash
bash scripts/install.sh --ubuntu --core --python --rust --dry-run
bash scripts/install.sh --ubuntu --core --python --rust
```

### 필요한 장비에서 추가

| 대상 | 적용 방법 |
| :--- | :--- |
| Docker·NVIDIA | [Docker 엔진·Compose](../../scripts/ubuntu/docker-setup.sh)와 [NVIDIA Container Toolkit](../../scripts/ubuntu/nvidia-setup.sh)은 필요한 장비에서 개별 적용합니다. |
| TeX·PDF | LaTeX용 `texlive-latex-extra`, `latexmk` 등 프로젝트에 필요한 패키지를 apt로 추가합니다. VS Code의 LaTeX Workshop은 공용 확장 목록에 있습니다. |
| TickTick·Slack·Google Drive·Office | 웹 앱을 먼저 사용합니다. 필요할 때 [TickTick](https://ticktick.com/download) 또는 [Slack](https://slack.com/help/articles/212924728-Download-Slack-for-Linux--beta-.)의 Linux 앱을 추가합니다. |
| DEVONthink·Zotero | DEVONthink는 Mac에서 유지하고 필요한 자료를 내보냅니다. Zotero는 로그인 후 라이브러리·첨부 동기화 설정을 확인합니다. |
| AI·클라우드 | Codex와 Claude Code는 장비에서 로그인합니다. 공용 MCP·스킬은 [에이전트 설정 적용 절차](../../README.md#에이전트-설정)를 사용합니다. Antigravity, `gcloud`, `runpodctl`은 프로젝트에 맞춰 추가합니다. |
| VMware 게스트 | [별도 스크립트](../../scripts/ubuntu/install.sh)의 기본 실행은 VMware 도구 설정과 재부팅을 포함합니다. |

Ubuntu 버전별 설치 계획과 사용자 설정 병합은 macOS에서 모의 검증했습니다.
실제 Ubuntu 설치와 GNOME에서 스택 창 앞뒤 전환은 장비에서 확인할 항목입니다.

[플랫폼 목록](README.md) · [원본 폴더](../../platform-configs/ubuntu-arm-2404/)
