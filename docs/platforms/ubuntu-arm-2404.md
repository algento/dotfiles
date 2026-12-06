# Ubuntu ARM

`ubuntu-arm-2404`는 기존 설정 모음의 이름이며 현재 Ubuntu bootstrap도 이 경로를 사용합니다.
아래는 설정 원본과 설치 스크립트 기준입니다. 실제 Ubuntu ARM 장비의 현재 상태를 새로 실측하지 않았습니다.

## Platform config

| 설정 | 원본 — `platform-configs/ubuntu-arm-2404/` 기준 | 적용 위치·방법 | 주요 구성·확인할 점 |
| :--- | :--- | :--- | :--- |
| 셸 | `home/.bashrc`, `.zshrc`, `.fzf.*` | 홈에 Stow 연결 | Bash·zsh 설정. zsh는 Oh My Zsh·Powerlevel10k와 자동완성 플러그인 참조 |
| Git·tmux | `home/.gitconfig`, `.gitignore`, `.tmux.conf` | 홈에 Stow 연결 | Git·tmux 사용자 설정 |
| 편집·포맷 | `home/.vimrc`, `.editorconfig`, `.gdbinit`, `.cmake-format.yaml` | 홈에 Stow 연결 | Vim·EditorConfig·GDB·CMake 포맷 설정 |
| Neovim | `nvim/.config/nvim/` | `~/.config/nvim/`에 연결 | Neovim 사용자 설정 |
| 터미널 | `ghostty/.config/ghostty/`, `kitty/.config/kitty/` | 해당 `~/.config/` 폴더에 연결 | 터미널 표시·입력 설정 |
| CLI·미디어 | `lazygit`, `lazydocker`, `yazi`, `mpv` 패키지 | 각 `~/.config/<도구>/`에 연결 | 각 도구 사용자 설정 |
| 보관된 Brewfile | `home/.Brewfile` | `~/.Brewfile`로 연결 | bootstrap의 Ubuntu 패키지 입력과는 별개 |

```bash
bash scripts/setup.sh platform ubuntu-arm-2404 --dry-run
bash scripts/setup.sh platform ubuntu-arm-2404
```

**설정과 설치의 차이:** `.zshrc`에는 Miniforge/Conda 초기화와 `/opt/homebrew`·
macOS용 TeX 경로가 남아 있습니다. 설치 모듈의 Python 구성은 pyenv·uv이며, 이 Ubuntu
설정에 모든 macOS 경로가 맞는다고 볼 수는 없습니다. 원본 보존 상태를 문서화한 것으로,
이번 작업에서 이 설정들을 자동 수정하지 않았습니다.

## Install

| 설치 대상 | 설치 방법·버전 | 선언·실행 위치 | 적용 조건 |
| :--- | :--- | :--- | :--- |
| Homebrew 기반 | apt로 빌드 도구·curl·file·Git 등을 준비한 뒤 Linuxbrew 설치 | `modules/brew.sh` | `--ubuntu` |
| 공용 CLI | `brew bundle`로 Git·tmux·Stow·bob·개발 도구·검색·파일 도구 등 설치 | [macOS 폴더의 Brewfile.common](../../platform-configs/macos/home/Brewfile.common) 공유 | `--ubuntu` |
| Ubuntu 핵심 도구 | apt로 Git·tmux·curl·Stow·build-essential(zsh 선택 시 zsh) 설치, `--shell`로 고른 셸로 로그인 셸 변경 | `modules/core.sh` | `--core`; 패키지 중 하나라도 없을 때 apt 단계 실행 |
| 셸 테마·플러그인 | zsh: Oh My Zsh·Powerlevel10k·자동완성·구문 강조·fzf-git 준비 / bash: ble.sh 빌드·설치 | `modules/core.sh` | `--core` |
| Neovim | bob으로 `0.12.0` 설치·선택 | `modules/core.sh` | `--core`, bob 사용 가능 시 |
| Python | apt로 빌드 의존성 준비, pyenv로 `3.11.11` 설치·글로벌 선택, uv 설치 | `modules/python.sh` | `--python` |
| Rust | rustup 설치·`stable` 기본 툴체인 선택 | `modules/rust.sh` | `--rust` |
| VS Code | 없고 `DISPLAY`가 있으면 Snap 설치; 확장은 공유 Brewfile로 동기화 | `modules/brew.sh`, [Brewfile.vscode](../../platform-configs/macos/home/Brewfile.vscode) | `--ubuntu`, GUI·code 감지에 따라 실행 |
| Docker 엔진 | Docker apt 저장소·엔진·Compose 플러그인 설치 | `scripts/ubuntu/docker-setup.sh` | 별도 수동 실행, bootstrap에 미연결 |
| NVIDIA 컨테이너 | apt 저장소·Toolkit 설치, Docker 런타임 구성·재시작 | `scripts/ubuntu/nvidia-setup.sh` | 별도 수동 실행, bootstrap에 미연결 |
| 장비·개발 환경 | VMware 도구·폰트·LLVM·CMake·Ghostty 등, 재부팅 포함 | `scripts/ubuntu/install.sh` | 별도 수동 도구, 일괄 실행 전 단계 확인 |

```bash
bash scripts/install.sh --ubuntu --core --python --rust --dry-run
bash scripts/install.sh --ubuntu --core --python --rust
# bash를 기본 셸로 쓰려면: zsh·Oh My Zsh 대신 ble.sh 설치
bash scripts/install.sh --ubuntu --core --shell bash
```

`--core`는 `--shell`로 고른 셸을 로그인 셸로 지정합니다. 생략하면 터미널에서는 물어보고,
비대화형 실행에서는 기존처럼 zsh를 사용합니다. DGX Spark 장비는 이 문서 대신
[DGX Spark](spark.md#bootstrap)의 규칙(bash 고정)을 따릅니다.

공용 Brewfile의 모든 항목이 각 Ubuntu 환경에서 설치 가능하다는 검증을 뜻하지 않습니다.
기존 프로젝트에는 Ubuntu 22.04·24.04·26.04 Docker 검증이 있으며, 이번 문서 개정에서는
ARM 장비의 설치·셸 로그인·GUI 앱을 다시 실행하지 않았습니다.

[플랫폼 목록](README.md) · [원본 폴더](../../platform-configs/ubuntu-arm-2404/)
