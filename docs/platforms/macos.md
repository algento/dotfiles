# macOS

설정은 4계층 프로필(`os/macos → common → profiles/macos → desktop`)과 `scripts/setup.sh profile macos`,
설치는 `scripts/install.sh --profile macos`를 기준으로 정리했습니다.
설치 표는 저장소의 설치 선언입니다. 2026-12-22에 Apple Silicon Mac의 패키지와 앱 목록을 대조했고,
2027-01-01에 4계층 프로필 전환과 셸·에이전트 연결을 실측 검증했습니다. 2027-01-02에는
깨끗한 macOS 26.6.2 가상머신에서 설치와 재실행을 확인했습니다([가상머신으로 설치 시험](#가상머신으로-설치-시험)).

## Platform config

| 설정 | 원본 — `platform-configs/` 기준 | 적용 위치·방법 | 주요 구성 |
| :--- | :--- | :--- | :--- |
| 셸 | `os/macos/shell/` (`.zshrc`, `.zshenv`, `.bashrc`), `common/shell/`, `profiles/macos/shell/` | 홈과 `~/.config/shell/`에 Stow 연결 (`--no-folding`) | 순수 zsh + Homebrew `zsh-autosuggestions`·`zsh-syntax-highlighting`, Catppuccin Mocha 셸 색상, zoxide·fzf 초기화 |
| 프롬프트 | `common/starship/.config/starship.toml` | `~/.config/starship.toml`에 Stow 연결 | Starship 배경색 없는 두 줄, 글자색으로 구분 (Catppuccin Mocha, `pixi`·`git_state` 등 유지) |
| Git·tmux | `common/git/`, `os/macos/git/`, `common/tmux/`, `profiles/macos/tmux/` | 홈과 `~/.config/{git,tmux}/`에 Stow 연결 | 공통 Git 설정 + macOS `gh` 자격증명, 제외 규칙, 공통 tmux + macOS 클립보드·옵션 |
| 편집·포맷 | `common/editor/` (`.vimrc`, `.editorconfig`, `.gdbinit`, `.cmake-format.yaml`) | 홈에 Stow 연결 | Vim(Brew fzf 자동 감지)·EditorConfig·GDB·CMake 포맷 설정 |
| Neovim | `profiles/macos/nvim/.config/nvim/` | `~/.config/nvim/`에 Stow 연결 | Neovim 0.12 네이티브 LSP, Treesitter `main`, C/C++·Rust·Python 스택 ([상세·키맵](../apps/nvim.md)) |
| 창·키보드 | `profiles/macos/aerospace/`, `profiles/macos/karabiner/` | 해당 `~/.config/` 폴더에 연결 | [AeroSpace](../apps/aerospace.md) 설정 v2·워크스페이스 1~9, Karabiner 키보드 설정 |
| 터미널 | `desktop/{ghostty,kitty}/`, `profiles/macos/{ghostty,kitty}/` | 해당 `~/.config/` 폴더에 연결 | 공통 터미널 설정 + macOS 전용 오버레이(`profile.conf`). kitty 탭 막대 오른쪽에 CPU·GPU·메모리·시간 표시(`tab_bar.py`, 5초 갱신) |
| CLI·미디어 | `common/{bat,lazygit,lazydocker,yazi}`, `profiles/macos/herdr`, `desktop/mpv` | 각 `~/.config/<도구>/`에 연결 (`herdr`는 `config.toml` 파일만 연결) | bat 테마와 각 도구 설정. [Herdr 키맵](../apps/herdr.md) · [Lazygit 기본 키맵](../apps/lazygit.md) · [Lazydocker 기본 키맵](../apps/lazydocker.md) |
| 문서 검사 | `profiles/macos/vale/.vale.ini` | `~/.vale.ini`에 연결 | Neovim `nvim-lint`의 `vale` 린터용 기본 설정 파일 |
| 에이전트 | `common/agents/` | Stow와 `sync-agents` 병합 | 공용 스킬·MCP·사용자 설정. Codex·Claude 런타임 설정은 로컬 실파일 유지 |
| 설치 목록 | `packages/Brewfile.macos`, `Brewfile.common`, `Brewfile.vscode` | 설치 모듈에서 원본 읽기 (홈에 연결하지 않음) | GUI 앱·공용 CLI·VS Code 확장 선언 |
| macOS 시스템 | `scripts/modules/macos_defaults.sh` — 플랫폼 폴더 밖 | `--profile macos` / `--macos` 설치 단계에서 `defaults write` | Dock 자동 숨김, Finder 확장자·숨김 파일·경로바·상태바 표시, 키 반복 `1/15`, 탭 클릭, PNG 스크린샷을 `~/Pictures/Screenshots`에 저장 |

```bash
# 설정만 연결: 4계층 프로필 전체 충돌을 먼저 검사합니다.
bash scripts/setup.sh profile macos --dry-run
bash scripts/setup.sh profile macos
# 일부 패키지만 연결
bash scripts/setup.sh profile macos --package shell --package nvim
```

에이전트의 관리 키 병합·백업은 [에이전트 설정 관리](../agents/global-management.md)를 따릅니다.
Stow 연결만으로 앱 설치나 MCP 서버 연결이 완료되지는 않습니다.
Claude Code 상태줄의 `5h left`와 `weekly left`는 각 구독 한도에서 남은 비율을 표시합니다.

[앱별 키맵 가이드](../apps/README.md)는 macOS 설정 기준입니다. Neovim은 macOS 커스텀 구성이고
DGX Spark의 LazyVim 구성과 다릅니다. 두 플랫폼의 공통 키와 재정의 예외는
[Neovim 키맵 대응표](../apps/nvim.md#3-1-sparklazyvim와의-키맵-대응)에 정리했습니다.
[tmux](../apps/tmux.md)는 기본 키맵에 macOS Prefix `Ctrl+s`를
적용해 읽습니다. [Herdr TUI](../apps/herdr.md)는 설치된 `0.9.5`의 기본 키맵을 정리했으며,
`herdr/.config/herdr/config.toml`을 Stow로 연결해 관리합니다.

[Yazi 단축키](../apps/yazi.md)는 설치된 `26.9.1` 기본값과 macOS 재정의를 구분합니다.
`z`는 fzf, `Z`는 zoxide이며, `l`·`m`·`f` 등은 저장소 키맵을 우선합니다.

**Python 환경 전환 (2027-01-01):** macOS의 `~/miniforge3`와 `~/.conda`를 제거하고 `uv` + `pixi` 체계로 정리했습니다. 기존 `conda base`의 에디터·CLI 도구(`ruff`, `black`, `pyright`, `pre-commit`, `cmakelang`)는 `uv tool`로 이관했고, VS Code·`~/.bash_profile`·Starship의 `miniforge`/`conda` 참조를 정리했습니다.

## Install

| 설치 대상 | 설치 방법·버전 | 선언·실행 위치 | 적용 조건 |
| :--- | :--- | :--- | :--- |
| Homebrew | 없으면 공식 설치 스크립트 실행 | `modules/brew.sh` | `--macos` |
| 개발 CLI | `brew bundle`: Git·tmux·Stow, C/C++ 도구, 검색·파일·컨테이너·언어 도구 등 | [Brewfile.common](../../platform-configs/packages/Brewfile.common) | `Brewfile.macos`이 포함 |
| GUI 앱·폰트 | `brew bundle`: AeroSpace·Ghostty·Karabiner·VS Code·Docker Desktop·에이전트 앱·연구 도구·폰트 등 | [Brewfile.macos](../../platform-configs/packages/Brewfile.macos) | `--macos` |
| App Store 앱 | `Brewfile.macos`의 `mas` 항목으로 설치 | `Brewfile.macos` | 기존 Apple 계정으로 로그인한 뒤 구입 항목 확인 |
| VS Code 확장 | 공용 확장과 macOS의 Codex Audio | [Brewfile.vscode](../../platform-configs/packages/Brewfile.vscode), [Brewfile.macos](../../platform-configs/packages/Brewfile.macos) | `--macos` |
| 전역 npm 도구 | Antigravity Claude Proxy·Bright Data CLI | `Brewfile.common`, `Brewfile.macos` | Homebrew로 Node.js 준비 |
| 셸 프롬프트·플러그인 | `--profile macos`: Homebrew로 `starship`, `zsh-autosuggestions`, `zsh-syntax-highlighting` 확인·설치 (레거시 `--macos`는 Oh My Zsh 유지) | `modules/core.sh`, `Brewfile.macos` | `--profile macos` / `--core` |
| Neovim | Homebrew로 bob 준비 후 `bob install/use 0.12.0` | `modules/core.sh` | `--core` |
| Python | `uv`(Python `3.11.15`) + `pixi`(Homebrew) 설치 | `modules/python.sh`, `Brewfile.common` | `--python` / `--macos` |
| Rust | rustup 설치 후 `stable`을 기본 툴체인으로 선택하고 `rust-analyzer` 컴포넌트 추가 | `modules/rust.sh` | `--rust` |

대표 항목만 표에 묶었습니다. 전체 패키지·확장 목록은 위 Brewfile 원본이 기준입니다.

2026-12-21 현재 Mac에서 Neovim `v0.12.0`, `rust-analyzer 1.90.0` 실행과 rustup의
`rust-analyzer`·`rust-src`·`clippy`·`rustfmt` 설치를 확인했습니다. Rust 서버는 `rustaceanvim`이 관리하도록
설정되어 있습니다. 실제 Rust 버퍼 연결·진단·디버깅은 이번 점검에서 미확인입니다.
기능별 키맵과 확인 절차는 [Neovim의 Rust 안내](../apps/nvim.md#rust-rust-analyzer-연결과-사용)를 따릅니다.

### 새 Mac에서 시작하기

새 Mac에는 `git`이 없으므로 Apple 명령줄 도구를 먼저 설치한 뒤 저장소를 받습니다.

```bash
xcode-select --install   # 설치 창에서 완료할 때까지 기다립니다
git clone https://github.com/algento/dotfiles.git ~/Github/dev-env/dotfiles
cd ~/Github/dev-env/dotfiles
```

App Store 앱까지 설치하려면 App Store에 먼저 로그인합니다. 그다음 미리보기와 설치를 실행합니다.

```bash
bash scripts/install.sh --profile macos --dry-run
bash scripts/install.sh --profile macos
```

- Homebrew를 설치하기 전에 관리자 암호를 묻습니다. SSH 명령 실행처럼 암호를 입력할 터미널이 없으면 안내를 출력하고 멈춥니다.
- MacTeX처럼 설치 프로그램을 쓰는 앱에서 암호를 다시 물을 수 있습니다.
- 앱을 설치하는 동안 `Installing ...` 뒤로 한동안 출력이 없을 수 있습니다. MacTeX는 특히 오래 걸립니다.

`--macos`는 Stow 연결과 시스템 환경설정까지 적용합니다. VS Code·Sublime Text·Obsidian의
개별 설정을 가져오려면 [앱 설정 적용 안내](../../README.md)를 따릅니다.
bootstrap은 Brewfile 설치 오류를 경고로 보고하고 다음 단계로 넘어갑니다.
설치 후 아래 명령으로 선언한 패키지의 설치 상태를 확인합니다.

```bash
brew bundle check --verbose --file=platform-configs/packages/Brewfile.macos
```

### 가상머신으로 설치 시험

설치 스크립트를 고친 뒤에는 [Tart](https://tart.run) 가상머신에서 처음부터 시험할 수 있습니다. Apple Silicon Mac이
필요하고, 전체 설치에 VM 디스크를 약 90GB 씁니다. 명령은 [`scripts/macos-vm.sh`](../../scripts/macos-vm.sh)에 모았습니다.

```bash
brew install --cask tart
bash scripts/macos-vm.sh create   # Apple 공식 이미지로 보존용 VM 생성
bash scripts/macos-vm.sh setup    # 창에서 아래 첫 설정을 마치고 시스템 종료
bash scripts/macos-vm.sh clone    # 시험용 VM으로 복제
bash scripts/macos-vm.sh start    # 시험용 VM 실행 (이 터미널은 그대로 둡니다)

# 다른 터미널에서
bash scripts/macos-vm.sh key      # 시험 전용 SSH 키 등록
bash scripts/macos-vm.sh push     # 커밋하지 않은 수정까지 현재 작업 폴더를 복사
```

첫 설정에서는 Apple 계정을 건너뛰고, 계정 이름을 `tester`로 만들고, FileVault를 끕니다. 바탕화면이 나오면
시스템 설정 → 일반 → 공유에서 원격 로그인을 켭니다. 암호는 이 VM에서만 쓸 값으로 정합니다.

설치는 암호를 입력해야 하므로 **VM 창의 터미널**에서 실행합니다.

```bash
cd ~/Github/dev-env/dotfiles && caffeinate -is script -q ~/install.log bash scripts/install.sh --profile macos; echo "exit=$?"
```

`exit=0`이 나오면 한 번 더 실행해 재실행도 통과하는지 보고, 이 Mac에서 결과를 확인합니다.

```bash
bash scripts/macos-vm.sh check
```

처음부터 다시 시험할 때는 시험용 VM을 `tart delete dotfiles-macos-run`으로 지우고 `clone`부터 반복합니다.

| VM에서 확인하지 못하는 항목 | 이유 |
| :--- | :--- |
| App Store 앱 | VM에서는 App Store 로그인이 실패할 수 있어 `push`가 `mas` 항목을 뺍니다. |
| Docker 컨테이너 실행 | macOS 게스트는 중첩 가상화를 지원하지 않는 것으로 알려져 있습니다. 앱 설치까지만 확인합니다. |
| Karabiner 키 입력, 앱 로그인·권한 | 실제 Mac에서 확인합니다. |

Tart가 제공하는 기성 이미지는 암호 없이 `sudo`가 되고 Gatekeeper가 꺼져 있어 새 Mac과 조건이 다릅니다.
그래서 Apple 공식 이미지를 씁니다.

### 클린 설치 후 복구 항목

| 대상 | 복구 방법 |
| :--- | :--- |
| VMware Fusion | [Broadcom 설치 안내](https://community.broadcom.com/vmware-cloud-foundation/blogs/jahnin-rajamoni/2026/12/01/download-and-install-vmware-fusion)에 따라 설치한 뒤 백업한 VM을 불러옵니다. |
| NVIDIA Sync·Isaac Sim WebRTC Streaming Client | [NVIDIA Sync](https://build.nvidia.com/spark/connect-to-your-spark/sync)와 [Isaac Sim 다운로드](https://docs.isaacsim.omniverse.nvidia.com/6.0.0/installation/download.html)에서 macOS 설치 파일을 받습니다. WebRTC 클라이언트는 대조 당시 2.0.0이었습니다. |
| Hermes Agent·Cua Driver | [Hermes](https://hermes-agent.nousresearch.com/)와 [Cua Driver](https://cua.ai/docs/cua-driver/quickstart)의 설치 안내를 따릅니다. Hermes 사용자 프로필과 실행 래퍼를 별도 백업에서 복구한 뒤 [Hermes 설정 보관본](../../app-configs/hermes/README.md)의 안내에 따라 `uv run --script scripts/sync-hermes apply --dry-run` 확인 후 관리 키를 병합합니다. Cua Driver는 초기 실행 안내에 따라 필요한 macOS 권한을 확인합니다. |
| Microsoft Defender Shim·LogiPluginService | 각각 Defender 및 Logitech 설치에 딸린 구성 요소입니다. 사용 중인 관리 정책이나 장치에 맞는 [Defender](https://support.microsoft.com/en-us/defender/getting-started-with-microsoft-defender)·[Logitech 설치](https://www.logi.com/en-us/discover/a/options-plus-guide)를 통해 복구합니다. 설치 제품의 세부 배포 경로는 미확인입니다. |
| Google Docs·Sheets·Slides 앱 아이콘 | [Google Drive for desktop](https://knowledge.workspace.google.com/admin/drive/set-up-drive-for-desktop-for-your-organization)에서 제공하는 바로가기입니다. Google Drive를 설치하고 로그인한 뒤 확인합니다. |
| Safari·Office·MacTeX·Karabiner의 구성 앱 | Safari는 macOS 기본 앱입니다. Word·Excel·PowerPoint는 `microsoft-office`, TeXShop 등 TeX 폴더 앱은 `mactex`, EventViewer와 VirtualHIDDevice Manager는 `karabiner-elements`로 복구합니다. Claude Code URL Handler는 Claude Code 실행 후 확인합니다. |
| Texifier | Brewfile의 cask가 기본 설치 경로입니다. 구입한 버전이 [Mac App Store판](https://apps.apple.com/us/app/texifier-latex-editor/id458866234?mt=12)이면 기존 계정의 구입 항목에서 그 버전을 설치합니다. |
| uv와 별도 Python 도구 | bootstrap의 `--python`을 실행한 뒤 `uv python install 3.11.15`, `uv tool install zotero-mcp-server==0.6.2`를 실행합니다. [SkillSpector](https://github.com/NVIDIA/skillspector)는 확인된 소스로 `uv tool install 'git+https://github.com/NVIDIA/skillspector.git@16cf2c354ef3d690d6e8e98e0f3b11e75e47eb16'`을 실행합니다. |
| oh-my-wiki | 기존 패키지 인덱스로 `pipx install oh-my-wiki==2.54.0`을 실행합니다. 소스는 [oh-my-wiki 저장소](https://github.com/dandacompany/oh-my-wiki)입니다. |
| Rust 도구 | `rustup component add rust-src clippy rustfmt`로 기존 구성과 맞춥니다. Cargo로 빌드한 `zotero-mcp` 0.4.0은 위의 Python 서버와 별개입니다. 설치 기록에 남은 로컬 소스가 현재 없어, 기존 소스를 복원한 경우 그 디렉터리에서 `cargo install --path . --locked`를 실행합니다. |
| `icu4c@77` | 기존 Mac에서 발견된 77.1_1 구버전 라이브러리입니다. [Homebrew 배포 종료](https://formulae.brew.sh/formula/icu4c@77)가 공지됐고 설치된 formula에서 이를 참조하는 항목은 확인되지 않았습니다. 정확히 이 버전에 링크한 프로젝트가 있다면 해당 프로젝트의 아카이브와 함께 복구합니다. |

앱 라이선스·계정 로그인·시스템 권한은 새 Mac에서 설정합니다. VM, Zotero 라이브러리,
DEVONthink 데이터베이스 등 앱 데이터는 각 앱의 백업에서 복구합니다.

설치 목록을 다시 대조할 때는 `brew bundle dump --file=/tmp/macos-installed.Brewfile`로
현재 패키지를 임시 파일에 출력하고, 저장소 Brewfile과 비교합니다. `code --list-extensions`와
`npm ls -g --depth=0`으로 확장과 전역 npm 도구를, `/Applications`와 `~/Applications`에서
수동 설치 앱을 확인합니다.

[플랫폼 목록](README.md) · [앱별 설정 · 키맵](../apps/README.md) · [원본 폴더](../../platform-configs/macos/)
