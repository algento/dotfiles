# WSL

Ubuntu 배포판 안의 설정·설치 기준입니다. Windows 호스트 구성은 [Windows 11](windows11.md)에 따로 정리했습니다.

4계층 프로필(`os/linux → common → profiles/wsl`, `desktop/` 제외)이 준비되어 있으며,
기존 실장비(2026-12-28 WSL2 Ubuntu 24.04 x86_64)는 레거시 `ubuntu-arm-2404` + `wsl` 구성으로 적용된 상태입니다.
**4계층 프로필의 실제 WSL2 장비 전환은 아직 미확인입니다.**

## Platform config

### 4계층 프로필 기준 (신규 선언 — 실장비 미전환)

| 설정 | 원본 — `platform-configs/` 기준 | 적용 위치·방법 | 주요 구성 |
| :--- | :--- | :--- | :--- |
| 셸 | `os/linux/shell/` (`.bash_profile`, `.bashrc`, `.inputrc`), `common/shell/`, `profiles/wsl/shell/` | 홈과 `~/.config/shell/`에 Stow 연결 (`--no-folding`) | Bash + ble.sh + Starship, WSL `~/.wsl/bin` PATH·`BROWSER`·pyenv 초기화. 장비별 설정은 `~/.config/shell/local.sh` |
| 프롬프트 | `common/starship/.config/starship.toml` | `~/.config/starship.toml`에 Stow 연결 | Starship `catppuccin-powerline` 두 줄 (Catppuccin Mocha) |
| Git·tmux | `common/git/`, `os/linux/git/`, `common/tmux/`, `profiles/wsl/tmux/` | 홈과 `~/.config/{git,tmux}/`에 Stow 연결 | 공통 Git + Linuxbrew `gh` 자격증명 + 로컬 `~/.gitconfig.local`, 공통 tmux + WSL `wl-clipboard` 복사 설정 |
| Neovim | `os/linux/nvim/.config/nvim/` | `~/.config/nvim/`에 Stow 연결 | LazyVim starter + 동적 `clangd` 감지(`mason = vim.fn.executable("clangd") ~= 1`) |
| CLI·편집 | `common/{bat,editor,lazygit,lazydocker,yazi,agents}` | 각 `~/.config/<도구>/`·홈에 연결 | GUI 패키지(`desktop/{ghostty,kitty,mpv}`)는 WSL 프로필에서 자동 제외 |
| WSL 유틸 | `profiles/wsl/bin/.wsl/bin/{open,xdg-open}` | `~/.wsl/bin/`에 Stow 연결 | 파일·폴더·URL을 Windows 기본 앱(`explorer.exe`)으로 열기 |
| Windows 터미널·앱 | `platform-configs/windows11/` | Windows 호스트에서 수동 적용 | Linux 홈 연결과 별도 |

```bash
# 4계층 프로필 적용 (충돌 시뮬레이션 후 실행)
bash scripts/setup.sh profile wsl --dry-run
bash scripts/setup.sh profile wsl
```

#### 기존 레거시 WSL2 장비에서 4계층으로 전환하는 절차

1. 저장소를 최신화합니다: `git pull`
2. 기존 레거시 링크를 해제합니다(로컬 `~/.zshrc.local`·`~/.gitconfig.local`은 건드리지 않음):
   `stow -d platform-configs/wsl -t ~ -D home` 및 `stow -d platform-configs/ubuntu-arm-2404 -t ~ -D home lazygit lazydocker nvim yazi`
3. 기존 `~/.zshrc.local`의 장비별 별칭·PATH를 `~/.config/shell/local.sh`로 옮깁니다(`~/.gitconfig.local`은 그대로 유지).
4. `ble.sh`·`starship`이 없으면 `bash scripts/install.sh --profile wsl --dry-run` 확인 후 실행하거나 `chsh -s /bin/bash`로 기본 셸을 Bash로 전환합니다.
5. `bash scripts/setup.sh profile wsl --dry-run` → `bash scripts/setup.sh profile wsl`을 실행하고 `bat cache --build`로 테마 캐시를 갱신합니다.

### 기존 실측 기록 (레거시 `ubuntu-arm-2404` + `wsl`)

2026-12-28 WSL2 Ubuntu 24.04(x86_64)에 `ubuntu-arm-2404` 구성을 적용했습니다. 저장소는 WSL의 `~/workspace/github/dotfiles`에 복제해 Stow로 연결합니다.
장비별 값은 저장소 밖에 둡니다. `~/.zshrc.local`은 별칭·PATH·히스토리, `~/.gitconfig.local`은 Windows Git Credential Manager를 쓰는 인증 헬퍼입니다.
기존 설정은 `~/.dotfiles-backup/wsl-20261228-151103/`에 있습니다.

VS Code는 WSL에 따로 설치하지 않고 Windows의 VS Code가 WSL 확장으로 접속합니다. 설정은 Windows 것을 쓰고, 확장은 WSL 쪽에도 설치됩니다.

### WSL에서 달라지는 동작

| 기능 | 동작 |
| :--- | :--- |
| 파일·폴더·URL 열기 | `open <대상>`이 Windows 기본 앱으로 엽니다. Yazi의 열기(`xdg-open`)도 같습니다 |
| 클립보드 | tmux 복사 모드와 Neovim yank·paste가 `wl-clipboard`로 Windows 클립보드를 씁니다 |
| 설치 | `install.sh`가 `wl-clipboard`·`locales`를 설치하고 `en_US.UTF-8`을 생성합니다. Mac VS Code 확장 목록은 건너뜁니다 |

## Install

| 설치 대상 | 설치 방법 | 자동화·현재 상태 |
| :--- | :--- | :--- |
| WSL·Ubuntu 배포판 | Windows에서 별도 준비 | 저장소에 호스트 설치 스크립트 없음 |
| 개발 CLI·셸·Neovim | `--profile wsl`: Ubuntu apt·Linuxbrew·ble.sh·Starship·bob (`--ubuntu --core`는 레거시 호환) | `--profile wsl` 또는 `--ubuntu --core` 선택 |
| herdr | Ubuntu Brewfile의 `brew "herdr"` | 2026-12-28 WSL에서 `0.9.5` 설치 확인 |
| Python | Ubuntu 모듈의 pyenv·Python `3.11.11`·uv | `--profile wsl` 포함 / `--python` 선택 |
| Rust | rustup·`stable` | `--profile wsl` 포함 / `--rust` 선택 |
| VS Code | Windows의 VS Code가 WSL 확장으로 접속 | WSL에서는 확장 목록을 자동 설치하지 않음 |

```bash
# WSL Ubuntu 셸에서 실행하는 4계층 설치 계획
bash scripts/install.sh --profile wsl --dry-run
```

실제 적용 명령과 세부 패키지는 [Ubuntu Install](ubuntu-arm-2404.md#install)에 있습니다.
2026-12-28에 실제 WSL2에서 설치, 링크, zsh 시작을 확인했습니다. GUI 앱 실행과 WSL에서의 GitHub 인증은 확인하지 않았습니다.

[플랫폼 목록](README.md)
