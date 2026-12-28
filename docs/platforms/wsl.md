# WSL

Ubuntu 배포판 안의 설정·설치 기준입니다. Windows 호스트 구성은 [Windows 11](windows11.md)에 따로 정리했습니다.

## Platform config

| 설정 | 원본 | 적용 위치·방법 | 현재 관리 상태 |
| :--- | :--- | :--- | :--- |
| WSL 전용 설정 | `platform-configs/wsl/home/` | 홈에 Stow 연결 | `.zshrc.wsl`, `.tmux.wsl.conf`, `.wsl/bin/open`·`xdg-open` |
| 셸·Git·tmux | `platform-configs/ubuntu-arm-2404/home/` 공유 | WSL Ubuntu의 홈에 Stow 연결 | Linuxbrew PATH, GitHub CLI 인증 헬퍼, tmux 사용자 설정 공유 |
| Neovim | Ubuntu의 `nvim/` 패키지 공유 | WSL Ubuntu의 `~/.config/nvim/`에 연결 | 필요한 패키지만 선택 가능 |
| 터미널·CLI | Ubuntu의 `lazygit`, `lazydocker`, `yazi` 공유 | 해당 Linux 사용자 설정 경로에 연결 | 화면용 `ghostty`, `kitty`, `mpv`는 WSL에서 연결하지 않음 |
| Windows 터미널·앱 | `platform-configs/windows11/` | Windows 호스트에서 수동 적용 | Linux 홈 연결과 별도 |

```bash
# WSL Ubuntu 셸에서 home 설정만 확인·적용
bash scripts/setup.sh platform ubuntu-arm-2404 --package home --dry-run
bash scripts/setup.sh platform ubuntu-arm-2404 --package home
```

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

WSL 설치 모듈은 `ubuntu-arm-2404`의 `home`·`lazydocker`·`lazygit`·`nvim`·`yazi`와 `wsl`을 연결합니다.
수동 적용은 `bash scripts/setup.sh platform wsl --dry-run` 후 `--dry-run` 없이 실행합니다.

## Install

| 설치 대상 | 설치 방법 | 자동화·현재 상태 |
| :--- | :--- | :--- |
| WSL·Ubuntu 배포판 | Windows에서 별도 준비 | 저장소에 호스트 설치 스크립트 없음 |
| 개발 CLI·셸·Neovim | Ubuntu의 apt·Linuxbrew·Oh My Zsh·bob 경로 공유 | `--ubuntu --core` 선택 |
| herdr | Ubuntu Brewfile의 `brew "herdr"` | 2026-12-28 WSL에서 `0.9.5` 설치 확인 |
| Python | Ubuntu 모듈의 pyenv·Python `3.11.11`·uv | `--python` 선택 |
| Rust | rustup·`stable` | `--rust` 선택 |
| VS Code | Windows의 VS Code가 WSL 확장으로 접속 | WSL에서는 확장 목록을 자동 설치하지 않음 |

```bash
# WSL Ubuntu 셸에서 실행하는 설치 계획
bash scripts/install.sh --ubuntu --core --python --rust --dry-run
```

실제 적용 명령과 세부 패키지는 [Ubuntu Install](ubuntu-arm-2404.md#install)에 있습니다.
2026-12-28에 실제 WSL2에서 설치, 링크, zsh 시작을 확인했습니다. GUI 앱 실행과 WSL에서의 GitHub 인증은 확인하지 않았습니다.

[플랫폼 목록](README.md)
