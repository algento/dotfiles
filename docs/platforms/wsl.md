# WSL

Ubuntu 배포판 안의 설정·설치 기준입니다. Windows 호스트 구성은 [Windows 11](windows11.md)에 따로 정리했습니다.

## Platform config

| 설정 | 원본 | 적용 위치·방법 | 현재 관리 상태 |
| :--- | :--- | :--- | :--- |
| WSL 전용 설정 | `platform-configs/wsl/` | 아직 적용 대상 없음 | 폴더가 비어 있음 |
| 셸·Git·tmux | `platform-configs/ubuntu-arm-2404/home/` 공유 | WSL Ubuntu의 홈에 Stow 연결 | Linuxbrew PATH, GitHub CLI 인증 헬퍼, tmux 사용자 설정 공유 |
| Neovim | Ubuntu의 `nvim/` 패키지 공유 | WSL Ubuntu의 `~/.config/nvim/`에 연결 | 필요한 패키지만 선택 가능 |
| 터미널·CLI·미디어 | Ubuntu의 `ghostty`, `kitty`, `lazygit`, `lazydocker`, `yazi`, `mpv` 공유 | 해당 Linux 사용자 설정 경로에 연결 | GUI 도구 필요 여부는 환경별 확인 |
| Windows 터미널·앱 | `platform-configs/windows11/` | Windows 호스트에서 수동 적용 | Linux 홈 연결과 별도 |

```bash
# WSL Ubuntu 셸에서 home 설정만 확인·적용
bash scripts/setup.sh platform ubuntu-arm-2404 --package home --dry-run
bash scripts/setup.sh platform ubuntu-arm-2404 --package home
```

WSL의 계정 외 값(인증 헬퍼 등)은 저장소에 넣지 않고 `~/.gitconfig.local`에 둡니다. 2026-12-28 관측: `~/.gitconfig`는 링크가 아닌
실파일이고 저장소 복제본이 없습니다. credential helper가 가리키는 `gh`와 `git-lfs`는 설치되어 있지 않습니다.

OS 감지는 WSL 여부를 기록하지만 전용 설정 원본을 선택하지 않습니다.
`setup.sh platform wsl`은 지원하지 않습니다. 자세한 공유 파일 구성은 [Ubuntu ARM](ubuntu-arm-2404.md)을 따릅니다.

## Install

| 설치 대상 | 설치 방법 | 자동화·현재 상태 |
| :--- | :--- | :--- |
| WSL·Ubuntu 배포판 | Windows에서 별도 준비 | 저장소에 호스트 설치 스크립트 없음 |
| 개발 CLI·셸·Neovim | Ubuntu의 apt·Linuxbrew·Oh My Zsh·bob 경로 공유 | `--ubuntu --core` 선택 |
| Python | Ubuntu 모듈의 pyenv·Python `3.11.11`·uv | `--python` 선택 |
| Rust | rustup·`stable` | `--rust` 선택 |
| VS Code | Ubuntu 모듈의 GUI·`code` 감지에 따라 Snap·확장 설치 시도 | Windows 호스트의 VS Code 설치·Remote 연결을 대신하지 않음 |

```bash
# WSL Ubuntu 셸에서 실행하는 설치 계획
bash scripts/install.sh --ubuntu --core --python --rust --dry-run
```

실제 적용 명령과 세부 패키지는 [Ubuntu Install](ubuntu-arm-2404.md#install)에 있습니다.
기존 WSL 검증 항목은 Ubuntu Docker 교차 검증으로 갈음한 기록이며, 실제 WSL2의
설치·셸·GUI 앱 실행 완료를 뜻하지 않습니다. 이번 문서 개정에서도 WSL을 새로 실행하지 않았습니다.

[플랫폼 목록](README.md)
