# Dotfiles

macOS·Ubuntu의 홈 설정과 앱별 설정을 보관하고, 셸 스크립트로 설치·적용하는 저장소입니다.
설정 원본은 `platform-configs/`와 `app-configs/`에 두고, 실행 코드는 `scripts/`에 둡니다.

## 디렉터리 역할

```text
dotfiles/
├── platform-configs/       # 홈 디렉터리 설정 (GNU Stow)
│   ├── os/                # OS 핵심 기반 (macos: zsh, linux: bash + .inputrc + git)
│   ├── common/            # 전 플랫폼 공통 CLI (shell, starship, git, tmux, yazi, bat, lazygit, lazydocker, editor)
│   ├── profiles/          # 장비·역할 특화 오버레이 (macos, linux-desktop, wsl, spark)
│   ├── desktop/           # 데스크탑 공통 GUI (ghostty, kitty, mpv)
│   ├── packages/          # 플랫폼별 Homebrew 설치 목록(Brewfile). 홈에 연결하지 않음
│   ├── macos/             # (기존 호환) macOS 패키지 및 공용 agents 원본
│   ├── ubuntu-arm-2404/   # (기존 호환) Ubuntu 패키지
│   ├── wsl/               # (기존 호환) WSL 추가분
│   ├── spark/             # (기존 호환) DGX Spark 패키지
│   └── windows11/         # Windows 설정 보관본
├── app-configs/            # 별도 대상에 적용할 앱 설정과 프로젝트 템플릿
│   ├── hermes/
│   ├── vscode/
│   ├── sublime/
│   ├── obsidian/
│   ├── cpp/
│   └── python/
├── scripts/                # 플랫폼·앱 설치 및 설정 자동화
│   ├── install.sh          # 패키지·런타임 설치 진입점
│   ├── macos-vm.sh         # Tart VM에서 macOS 설치 시험
│   ├── setup.sh            # 저장된 설정만 적용하는 진입점
│   ├── modules/            # 설치 단계별 구현
│   ├── lib/                # 경로 탐색과 공용 함수
│   ├── ubuntu/             # Ubuntu 개별 설치 스크립트
│   ├── sync-agents         # 에이전트 설정의 관리 항목 병합
│   ├── sync-hermes         # Hermes 프로필 YAML의 관리 키 병합
│   ├── tests/              # 격리 환경에서 실행하는 테스트
│   └── legacy/             # 과거 설치 스크립트 보관
├── docs/                   # 현재 사용법·수동 설정 가이드·과거 이력
│   ├── agents/             # 에이전트 설정·MCP·공유 스킬의 사용법
│   ├── platforms/          # 플랫폼별 설정·적용 범위와 Spark 수동 기록
│   └── archive/            # 날짜별 과거 계획·인수인계·검증 기록
├── logs/                   # 장비별 작업 로그 ({플랫폼}-YYYY-MM-DD.md)
└── backup/                 # 과거 설정 보관본
```

문서별 역할은 [문서 안내](docs/README.md)에서 확인합니다. 프로젝트 일정과 승인·
인수인계는 별도의 `dev-env-management` 프로젝트에서 관리하며, 이 저장소의 현재
실행 안내와 지난 작업 기록을 구분합니다.

`platform-configs/<플랫폼>/<패키지>/` 안의 경로는 홈 디렉터리 기준입니다.
예를 들어 `macos/home/.zshrc`는 `~/.zshrc`로, `macos/nvim/.config/nvim/`은
`~/.config/nvim/`으로 연결합니다. GNU Stow가 이 상대 심볼릭 링크를 관리합니다.

`app-configs/`는 홈 구조와 별도로 적용하는 설정 모음입니다. VS Code 사용자 설정,
Obsidian 볼트 설정, C++·Python 프로젝트 템플릿처럼 적용 위치가 다른 파일을 보관합니다.
설정의 분류는 앱 이름보다 배치 방식으로 정합니다. Neovim처럼 홈 구조로 관리하는
설정은 `platform-configs/`에 그대로 둡니다.

## 플랫폼 설정 적용

설치된 도구의 설정만 연결하려면 Bash와 GNU Stow가 필요합니다. 저장소 루트에서 실행합니다.

```bash
# 권장: 4계층 프로필(os -> common -> profile -> desktop)로 확인·적용합니다.
bash scripts/setup.sh profile macos --dry-run
bash scripts/setup.sh profile macos
bash scripts/setup.sh profile linux-desktop --dry-run
bash scripts/setup.sh profile wsl --dry-run
bash scripts/setup.sh profile spark --dry-run

# 기존 플랫폼 폴더 단위 적용(하위 호환)
bash scripts/setup.sh platform macos --dry-run
bash scripts/setup.sh platform macos --package home --package nvim
```

`--target DIR`을 지정하면 홈 대신 미리 만든 디렉터리에 적용합니다. 모든 패키지의 충돌을
먼저 검사하므로 기존 실파일이나 다른 원본을 가리키는 링크가 있으면 중단합니다.
기존 파일은 직접 비교하고 백업한 뒤 다시 실행합니다. 같은 설정을 반복 적용해도
추가로 변경하지 않습니다.

`ubuntu-arm-2404`는 기존 Ubuntu 설정 모음의 이름입니다. 이 명령은 패키지를 설치하거나
CPU·OS 버전 호환성을 검증하지 않습니다. Windows11은 Stow 대상이 아니라서 자동 적용 명령에서
거부합니다. `wsl`은 WSL 전용 추가분입니다. Ubuntu/WSL bootstrap은
`ubuntu-arm-2404`(WSL은 `wsl` 추가)를, `/etc/dgx-release`가 DGX Spark인 장비는 `spark` 설정 모음을 사용합니다.

## 앱 설정 적용

앱 설정은 지정한 대상 디렉터리에 **복사**합니다. 대상은 먼저 만들어 두어야 합니다.
스크립트가 앱의 설치 위치를 추측하거나 실행 중인 앱을 다시 시작하지 않습니다.

```bash
# VS Code의 설정 파일 하나만 선택해서 확인합니다.
mkdir -p "$HOME/Library/Application Support/Code/User"
bash scripts/setup.sh app vscode \
  --target "$HOME/Library/Application Support/Code/User" \
  --file settings.json --dry-run

# --dry-run을 빼면 적용합니다.
bash scripts/setup.sh app vscode \
  --target "$HOME/Library/Application Support/Code/User" \
  --file settings.json

# C++ 프로젝트 템플릿 전체를 적용합니다.
mkdir -p /tmp/my-cpp-project
bash scripts/setup.sh app cpp --target /tmp/my-cpp-project
```

`--file`은 앱 폴더 안의 상대 파일 경로이며 여러 번 지정할 수 있습니다. 생략하면 숨김 파일을
포함한 해당 앱 폴더의 모든 파일을 복사합니다. 보관용 파일도 포함하므로, 기존 앱에 적용할 때는
필요한 파일을 선택하세요. 예를 들어 Obsidian은 볼트의 `.obsidian/`을 대상으로 삼고
`--file appearance.json`처럼 선택할 수 있습니다. 여기서 보관하는 `workspace.json`은
작업 상태가 담긴 스냅샷입니다. 루트의 `obsidian-custom_list_styles.css`는 별도 보관 파일입니다.

내용이 같은 파일은 건너뜁니다. 덮어쓸 기존 파일이나 링크는 대상 디렉터리 아래
`.dotfiles-backup/<실행 시각>-<프로세스 ID>/`에 원래 상대 경로로 보관합니다.
복구할 때는 백업과 현재 파일을 비교한 뒤 필요한 파일을 원래 위치로 돌려놓습니다.
대상 하위 폴더가 심볼릭 링크인 경우에는 예상 밖 경로에 쓰지 않도록 중단합니다.

## 도구 설치

새 환경에서 패키지와 런타임까지 설치하려면 기존 bootstrap을 사용합니다.
아래 명령은 저장소 전체를 로컬에 받은 상태에서 실행합니다.

```bash
bash scripts/install.sh --help
# 권장: 4계층 프로필 기준 설치 계획 확인·실행
bash scripts/install.sh --profile macos --dry-run
bash scripts/install.sh --profile linux-desktop --dry-run
bash scripts/install.sh --profile wsl --dry-run
bash scripts/install.sh --profile spark --dry-run

# 기존 옵션별 실행
bash scripts/install.sh --macos --core --python --rust --dry-run
# Ubuntu GNOME Desktop: 개발 환경, 데스크톱 앱, 터미널, 창 관리
bash scripts/ubuntu/install-24.04.sh --dry-run
bash scripts/ubuntu/install-26.04.sh --dry-run
```

`--macos`·`--ubuntu` 설치 단계는 `setup.sh platform`을 통해 홈 설정도 연결합니다.
Ubuntu Desktop bootstrap은 새 VS Code 프로필과 기존 Obsidian vault의 누락된 스니펫도 설정합니다.
Ubuntu GNOME에서 창 타일링만 추가하려면 `bash scripts/install.sh --tiling`을 실행합니다.
버전별 설치 범위와 실행 조건은 [Ubuntu 설치 안내](docs/platforms/ubuntu-arm-2404.md#install)에 있습니다.
`scripts/ubuntu/install.sh`의 기본 실행은 VMware 도구 설치와 재부팅을 포함합니다.
Docker·NVIDIA용 보조 스크립트와 `scripts/legacy/`, `backup/`은 개별 작업에 사용합니다.

## 에이전트 설정

에이전트의 공용 스킬·MCP 명세·이식 가능한 사용자 설정은
`platform-configs/common/agents/`에서 관리합니다.

```bash
uv run --script scripts/sync-agents check
uv run --script scripts/sync-agents --help
```

`sync-agents`에는 Python 3.11 이상과 uv가 필요합니다. 선언된 의존성은 uv가 준비합니다.
Codex의 `~/.codex/config.toml`과 Claude의 `~/.claude/settings.json`은
런타임 상태를 보존하는 로컬 실파일입니다. Stow로 연결하지 않고 관리 대상으로 선언한
항목만 병합합니다. 적용·백업·복구 절차는 [전역 관리 방안](docs/agents/global-management.md)을
참조하세요.

## 설정을 추가할 때

- 홈 기준으로 연결할 설정은 `platform-configs/<플랫폼>/<패키지>/`에 홈과 같은 구조로 둡니다.
- 앱이나 프로젝트별로 복사할 설정은 `app-configs/<이름>/`에 둡니다.
- 설치·적용 로직은 `scripts/`에 두고, 경로는 실행 위치가 아닌 저장소 위치를 기준으로 계산합니다.
- 계정·인증 정보, 세션·캐시, 로컬 환경 변수는 설정 원본에 넣지 않습니다.
- 플랫폼 설정은 Stow 시뮬레이션으로, 앱 설정은 임시 대상으로 먼저 검증합니다.

## 검증

```bash
python3 -B -m unittest discover -s scripts/tests -p test_setup.py
uv run --with tomlkit==0.13.3 python -B -m unittest discover \
  -s scripts/tests -p test_sync_agents.py
```

격리 테스트는 임시 디렉터리에만 설정을 적용합니다. 실제 홈에 대한 Stow 검사는
`bash scripts/setup.sh platform macos --dry-run`으로 수행합니다.
