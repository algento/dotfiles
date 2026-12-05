# Windows 11

현재 저장소에는 앱 설정 보관본이 있습니다. Windows 장비의 설치 목록이나 적용 결과는 새로 실측하지 않았습니다.

## Platform config

| 설정 | 원본 — `platform-configs/windows11/` 기준 | 적용 방법 | 현재 관리 상태 |
| :--- | :--- | :--- | :--- |
| Alacritty | `alacritty/alacritty.yml`, `alacritty.toml`, `themes/` | 앱 버전에 맞는 형식·사용자 설정 경로를 확인해 수동 적용 | 설정·테마 보관본 |
| Windows Terminal | `windows_terminal_settings.json` | 기존 사용자 설정을 백업·비교한 뒤 선택 적용 | 설정 보관본 |
| 터미널 참고 설정 | `references/terminal-settings.json` | 위 설정과 비교하여 필요한 항목 선택 | 별도 참고본, 자동 병합 없음 |
| Visual Studio | `references/CHERNOVS.vssettings` | 앱의 설정 가져오기 기능으로 선택 적용 | 참고 설정 |
| CMake | `references/cmake_example.bat` | 대상 프로젝트 경로·빌드 옵션 확인 후 사용 | 실행 예제, 홈 설정 아님 |

이 폴더는 홈 구조의 Stow 패키지가 아니며 `setup.sh platform windows11`도 지원하지 않습니다.
원본을 홈에 통째 연결하지 않습니다. 앱 버전과 실제 대상 경로는 적용할 Windows 장비에서 확인해야 합니다.

## Install

| 설치 대상 | 이 저장소의 설치 방법 | 설치 상태 근거 |
| :--- | :--- | :--- |
| Alacritty·Windows Terminal | 전용 설치 스크립트 없음. 앱 설치 후 위 설정 선택 적용 | 설정 파일 존재만 확인, 설치 여부 미확인 |
| Visual Studio·CMake | 전용 설치 스크립트 없음. 참고 파일만 보관 | 설치 버전·실행 결과 미확인 |
| WSL·Ubuntu 배포판 | Windows 측 설치 자동화 없음 | [WSL 안내](wsl.md)에 Linux 안의 구성 별도 정리 |

`scripts/install.sh`는 Windows 네이티브 설치를 지원하지 않습니다. 설정 보관본의 존재를
앱 설치 완료로 표시하지 않습니다. 설치·설정 가져오기·복구는 실제 Windows 환경에서 별도 확인합니다.

[플랫폼 목록](README.md) · [원본 폴더](../../platform-configs/windows11/)
