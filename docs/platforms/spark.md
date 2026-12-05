# DGX Spark

기존 장비 기록 기준의 구성 요약입니다. ARM64·Ubuntu Linux·Bash 환경에서 관측한 설정과
설치 결과이며, 현재 장비를 다시 실측하지 않았습니다. 명령·로그·문제 해결 과정은
[수동 설정 상세 기록](references/spark-setup.md)에 보존했습니다.

## Platform config

| 설정 | 장비의 설정 위치 | 설정 내용·적용 방법 | 저장소 관리 상태 |
| :--- | :--- | :--- | :--- |
| Spark 전용 원본 | `platform-configs/spark/` | 아직 Stow 패키지·자동 적용 없음 | 폴더가 비어 있음 |
| Bash 초기화 | `~/.bashrc`, `~/.bash_profile` | Linuxbrew·bob PATH·Isaac ROS·zoxide 초기화. 로그인 셸에서 `.bashrc` 로드 | 장비별 수동 설정 기록 |
| Bash 편집·프롬프트 | `~/.local/share/blesh/`, `~/.config/starship.toml` | ble.sh를 `--noattach`로 로드하고 Starship 초기화 뒤 부착. 프롬프트는 한 줄·추가 줄바꿈 없음 | 기록에 설정 예시 보존 |
| 입력·히스토리 | `~/.inputrc` | 대소문자 무시 완성, 메뉴 완성, 접두사 히스토리 검색 | 기록에 동작 요약 보존 |
| 로케일 | `~/.pam_environment` | 기본 언어 `en_US.UTF-8`, 일부 한국어 지역 형식 유지 | 당시 장비 설정 |
| Neovim | `~/.local/share/bob/nvim-bin/` | bob 실행 경로를 Bash PATH에 추가 | 당시 별도 Neovim config 없음 |
| Ghostty | `~/.config/ghostty/config.ghostty` | 당시 빈 설정 파일 | 미구성 상태로 기록 |
| tmux·tmuxinator | 사용자 설정·세션 파일 | 도구는 설치했으나 세션 설정은 미완료로 기록 | 공용 원본에 반영되지 않음 |
| Isaac ROS | `~/workspaces/isaac_ros-dev/`, `ISAAC_ROS_WS` | 워크스페이스 경로를 셸 환경변수로 지정 | 수동 구성 |
| RustDesk | `~/.config/rustdesk/`, `rustdesk.service` | 공식 deb·systemd 서비스·X11·직접 접속 구성 | 상세 기록에 설정·재부팅 점검 보존 |
| 로그인 화면 | `/etc/gdm3/custom.conf` | X11 세션·자동 로그인 설정 | 장비의 원격 화면 공유 구성 |
| Isaac Sim 스트리밍 | 컨테이너 실행 인자·환경변수 | 호스트 주소·시그널·미디어 포트 지정, 웹 뷰어 컨테이너와 연결 | 실행 예시·포트·실패 원인 기록 |

`setup.sh platform spark`은 지원하지 않습니다. 표의 장비 설정은 아직
`platform-configs/spark/`로 옮겨진 원본이 아니므로, clone·Stow만으로 재현되지 않습니다.
설정별 실제 명령과 파일 내용은 [상세 기록](references/spark-setup.md)에서 확인합니다.

## Install

| 설치 대상 | 설치·구성 방법 | 기록된 버전·상태 |
| :--- | :--- | :--- |
| 시스템·빌드 기본 | apt로 업데이트·로케일·build-essential·procps·curl·file·Git 준비 | 수동 실행 기록 |
| Homebrew | Linuxbrew 설치 후 `/home/linuxbrew/.linuxbrew/`를 셸에서 초기화 | 설치·사용 기록 |
| CLI | brew로 yazi·lazygit·lazydocker·tmux·tmuxinator·fzf·zoxide·btop 등 설치 | 설치 기록, 전체 버전 목록 없음 |
| Neovim | `brew install bob`, bob으로 설치·선택 | Neovim `0.12.0` 실행 확인 기록 |
| 프롬프트·Bash 편집 | Starship은 brew, ble.sh는 외부 저장소를 clone·make하여 `~/.local`에 설치 | 셸 초기화 순서·문제 해결 기록 |
| Ghostty | Ubuntu용 외부 설치 스크립트 | 설치 기록. 렌더링 문제와 미완료 설정도 기록 |
| Python 기본 | 시스템 Python·pip 사용 | Python `3.12.3`; pyenv `3.11.11` 구성과 별개 |
| Docker·NVIDIA 런타임 | 기존 설치를 사용하고 docker 그룹·런타임·GPU 컨테이너 확인 | Docker `29.2.1` 등 관측. 설치 명령은 history에 없어 설치 경로는 확인 필요 |
| Isaac ROS | NVIDIA apt 저장소 등록·`isaac-ros-cli` 설치·Docker 초기화 | `release-4.4`·Ubuntu noble 기준 기록 |
| Isaac Sim·웹 뷰어 | NGC 컨테이너 이미지와 별도 웹 뷰어 이미지 사용 | 최종 사용 이미지 `isaac-sim:6.0.1`, 스트리밍 성공·시행착오 기록 |
| RustDesk | 공식 aarch64 `.deb`를 apt로 설치 | `1.3.8` 기준 절차. brew 시도 후 교체 |
| 3DGS 개발 환경 | brew로 uv 준비, 프로젝트에서 Python `3.12`·PyTorch·gsplat 관리, apt로 Python 헤더 준비 | `~/workspaces/3dgs-lab`; CUDA 13.0용 PyTorch·렌더링 스모크 테스트 기록 |
| VS Code Remote | Mac의 Remote-SSH로 접속하고 원격 확장 사용 | Python·C/C++·AI·편집 확장 목록 보존 |
| AI CLI | Claude Code는 brew 설치, Copilot은 실행 시도 기록 | Copilot 설치 방법은 확인 필요 |
| 원격·브라우저 기타 | Tailscale 사용 기록, Firefox·Chromium 등 실행 시도 | 브라우저 최종 설치·동작은 항목별 확인 필요 |
| 폐기한 원격 환경 | TigerVNC·XFCE를 시도한 뒤 제거 | 현재 구성에서 제외한 과정은 상세 기록에 보존 |

이 버전들은 기존 장비 기록의 관측값입니다. 최신 설치 지침이나 이번 문서 개정에서
재검증한 결과로 사용하지 않습니다. 특히 Docker·GPU 런타임의 설치 출처가 불분명한 부분과
미완료 구성은 [상세 기록](references/spark-setup.md)에 남아 있습니다.

Spark 전용 설치 스크립트는 없습니다. 일반 Ubuntu bootstrap의 설치 선언을 이 장비에서
모두 검증한 것은 아니며, 필요한 항목을 장비 상태와 비교해 수동 적용합니다.

[플랫폼 목록](README.md) · [수동 설정·검증 상세 기록](references/spark-setup.md)
