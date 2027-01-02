# 플랫폼별 설정

`platform-configs/`의 플랫폼 이름과 같은 문서 이름을 사용합니다. 각 플랫폼은
두 섹션으로 정리합니다. 명령은 저장소 루트에서 실행합니다.

- **Platform config:** 무엇을 설정하는지, 원본과 적용 위치, 연결·병합·수동 설정 방법.
- **Install:** 어떤 도구를 어떤 방법·버전으로 설치하는지, 실행 옵션과 설치 상태의 근거.

macOS·Ubuntu·WSL의 설치 표는 스크립트의 선언을 기준으로 합니다. Windows는
보관 파일과 미확인 설치 상태를, Spark는 장비에서 관측한 기록을 기준으로 합니다.
설정 원본이나 설치 선언이 있다는 사실을 현재 장비의 설치 완료로 표시하지 않습니다.
Spark의 긴 명령·문제 해결 과정은 [상세 기록](references/spark-setup.md)으로 연결합니다.

| 플랫폼 | 설정 원본 | 적용 방식 | 문서 |
| :--- | :--- | :--- | :--- |
| macOS | `platform-configs/macos/` | Stow와 bootstrap 지원 | [macOS](macos.md) |
| Ubuntu 24.04·26.04 | `platform-configs/ubuntu-arm-2404/` | 공통 Stow 설정과 버전별 데스크톱 설치 | [Ubuntu](ubuntu-arm-2404.md) |
| Windows 11 | `platform-configs/windows11/` | 파일 보관, 앱별 수동 적용 | [Windows 11](windows11.md) |
| WSL | `platform-configs/wsl/`(추가분) | Ubuntu 설정 공유에 WSL 전용 설정을 Stow로 추가 | [WSL](wsl.md) |
| DGX Spark | `platform-configs/spark/` | Stow 지원, 설치는 수동 | [DGX Spark](spark.md) |

`setup.sh profile`은 4계층(`os → common → profile → desktop`) 조합으로 `macos`·`linux-desktop`·`wsl`·`spark`를 적용합니다(`--no-folding`).
기존 `setup.sh platform`이 직접 받는 이름은 `macos`·`ubuntu-arm-2404`·`spark`·`wsl`입니다.
Homebrew 설치 목록은 `platform-configs/packages/`에 모았고, 홈에 연결하지 않고 설치 모듈이 직접 읽습니다.
플랫폼 폴더가 있다는 사실만으로 자동 적용을 지원하는 것은 아닙니다.
`windows11`의 Stow 적용은 아직 구현되어 있지 않습니다.

## 공통 적용 방식

```bash
# 권장: 4계층 프로필 기준 확인·적용
bash scripts/setup.sh profile macos --dry-run
bash scripts/setup.sh profile spark --dry-run

# 기존 플랫폼 폴더 기준 확인·적용
bash scripts/setup.sh platform macos --dry-run
bash scripts/setup.sh platform macos --package home

# 미리 만든 디렉터리를 대상으로 삼을 수 있습니다.
mkdir -p /tmp/dotfiles-home
bash scripts/setup.sh platform ubuntu-arm-2404 \
  --target /tmp/dotfiles-home --dry-run
```

Stow는 각 패키지 안의 상대 경로를 대상 디렉터리에 연결합니다. 예를 들어
`home/.zshrc`는 대상의 `.zshrc`가 됩니다. 기존 파일과 충돌하면 전체 선택을
사전 검사하는 단계에서 중단합니다. 비교·백업 후 충돌을 해결하고 다시 적용합니다.

도구 설치까지 필요한 경우에는 각 문서의 `scripts/install.sh` 예를 사용합니다.
앱별 별도 대상에 복사할 설정은 [저장소 README](../../README.md)의
`app-configs` 적용 방법을 따릅니다. 에이전트 관리 항목 병합은
[에이전트 설정 관리](../agents/global-management.md)를 확인합니다.

## 문서 유지 기준

- 실제 파일이 있는 위치와 앞으로 사용할 빈 폴더를 구분합니다.
- 자동화 명령과 장비에서 수동으로 수행한 절차를 구분합니다.
- 검증한 환경과 아직 실행하지 않은 플랫폼을 명시합니다.
- 장비별 과거 버전·경로·주소를 새 환경의 기본값으로 단정하지 않습니다.
- 스크립트의 지원 범위를 바꿀 때 해당 플랫폼 문서와 이 표도 함께 확인합니다.
