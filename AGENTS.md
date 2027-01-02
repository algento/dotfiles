# AGENTS.md

이 저장소에서 작업하는 에이전트를 위한 규칙입니다. 자세한 사용법은 [README](README.md)와
[문서 안내](docs/README.md)를 따르고, 여기에는 작업 전에 알아야 할 경계와 절차만 적습니다.

## 저장소 성격

dotfiles는 세 가지를 보관합니다.

| 종류 | 위치 | 성격 |
| :--- | :--- | :--- |
| 플랫폼 홈 설정 | `platform-configs/{os,common,profiles,desktop}/` (신규 4계층) 및 `platform-configs/<플랫폼>/<패키지>/` (기존 호환) | GNU Stow로 홈에 심볼릭 링크(`platform-configs/packages/`의 Brewfile은 제외). **저장소를 고치면 그 장비의 설정이 바로 바뀝니다** |
| 앱 설정 백업 | `app-configs/` (Hermes, VS Code, Sublime, Obsidian, C++·Python 템플릿) | 홈 구조가 아닌 별도 대상에 복사·적용하는 설정의 보관본 |
| 컨테이너·원격 환경 파일 | `scripts/dockerfile_runpod_*` 등 | RunPod 같은 원격 GPU 환경용 Dockerfile과 설치 스크립트 |

코드는 `scripts/`(설치·적용·테스트)에 있고, 지난 작업 기록은 `logs/`와 `docs/archive/`에 있습니다.
`backup/`과 `scripts/legacy/`는 과거 보관본이며 현재 절차가 아닙니다.

플랫폼은 `macos`, `ubuntu-arm-2404`, `windows11`, `spark`(DGX Spark)와 `wsl`입니다. `wsl`은
`ubuntu-arm-2404` 설정을 공유하고 WSL 전용 추가분만 `platform-configs/wsl/`에 둡니다. 이름은 `platform-configs/`의 폴더와 `docs/platforms/`의 문서에 대응합니다.

### 공유 원본 (플랫폼 이름과 다른 경우)

- `platform-configs/common/agents/`는 **모든 플랫폼의 에이전트 설정 원본**입니다
  (Claude Code 상태줄 `statusline-command.sh`, MCP·스킬 명세 등). 고치면 다른 플랫폼에도 영향이 갑니다.
- 플랫폼 폴더 사이에는 같은 파일이 복사되어 있는 경우가 많습니다(예: `spark`는 `macos`를 바탕으로 만듦).
  한쪽을 고칠 때 같은 내용이 다른 플랫폼에도 있는지 확인하고, 함께 바꿀지 사용자에게 묻습니다.

## 안전 경계

- 홈에 적용하는 명령(`scripts/setup.sh`, `scripts/install.sh`, `scripts/sync-agents apply`)은 먼저
  `--dry-run`(또는 `plan`)으로 변경과 충돌을 확인한 뒤 실행합니다.
- 기존 실파일을 링크로 바꿀 때는 먼저 내용을 비교하고 백업합니다. 백업은 저장소 밖(예: `~/.dotfiles-backup/`)에 둡니다.
- 삭제, 덮어쓰기, `push`, 권한·보안 설정 변경은 사용자가 요청한 뒤에만 합니다.
  이전 승인이 다른 작업으로 이어지지 않습니다.
- 인증 정보·토큰·세션·캐시(`~/.config/gh`, `.credentials*`, `auth.json` 등)는 읽지도, 저장소로 옮기지도 않습니다.
  `.gitignore`의 제외 규칙을 풀지 않습니다.
- 장비를 실측하지 않은 플랫폼 문서는 "관측"이 아니라 "선언"입니다. 현재 장비가 아닌 플랫폼의 설치 상태를 단정하지 않습니다.
- 다른 에이전트나 서브에이전트가 보고한 결과는 직접 확인합니다. 요청하지 않은 설정 변경이 있으면 사용자에게 알립니다.

## 작업 절차

1. 현재 장비를 확인합니다(`scripts/lib/detect.sh`의 환경 감지 및 `scripts/lib/paths.sh`의 플랫폼 판별, DGX Spark는 `/etc/dgx-release`).
2. 원본을 `platform-configs/` 또는 `app-configs/`에서 수정합니다. 홈의 링크 대상을 직접 고치지 않습니다.
3. 적용합니다(`bash scripts/setup.sh profile <이름> --dry-run` 또는 `platform <이름> --dry-run` 후 실행).
4. 실제로 동작하는지 검증합니다. 확인하지 못한 것은 "미확인"으로 적습니다.
5. 해당 플랫폼 문서(`docs/platforms/<플랫폼>.md`)와 작업 로그를 갱신합니다.
6. 요청이 있으면 커밋합니다.

## 검증과 테스트

```bash
# 전체 테스트 (tomlkit·mcp·pyyaml은 uv가 임시로 준비)
uv run --with tomlkit==0.13.3 --with mcp==2.3.0 --with pyyaml==6.0.2 python -B -m unittest discover -s scripts/tests

# 설치 스크립트의 계획만 확인
bash scripts/install.sh --dry-run
DRY_RUN=1 bash scripts/modules/core.sh      # 모듈 내부 명령 확인

# 에이전트 설정 관리 항목 검사 (파일을 바꾸지 않음)
uv run --script scripts/sync-agents check
```

- 의존성 없이 `python -m unittest`만 실행하면 `tomlkit`·`mcp` 때문에 2건이 실패합니다. 위 명령을 씁니다.
- 새 스크립트 동작을 바꾸면 `scripts/tests/`에 테스트를 추가합니다(격리된 임시 홈·저장소에서 실행).
- 스크립트에서 파이프로 이어지는 명령은 dry-run에서 출력 문자열이 실행되지 않는지 확인합니다
  (`run_cmd ... | sh` 형태는 `run_cmd sh -c '...'`로 씁니다).
- Dockerfile은 변경 시 빌드 가능 여부를 확인하거나 확인하지 못했다고 적습니다.
  베이스 이미지·CUDA·PyTorch 버전은 파일 이름과 `FROM` 줄을 함께 고칩니다.

## 문서와 로그

- 문서·로그·커밋 메시지는 한국어로, 표 중심으로 씁니다. 코드와 명령은 영어 그대로 둡니다.
- 플랫폼 문서는 **Platform config**(원본·적용 위치)와 **Install**(설치 방법·버전) 표로 구성합니다.
  설치 선언과 실제 관측을 구분합니다.
- 작업 로그는 `logs/{플랫폼}-YYYY-MM-DD.md`입니다. 작업 단위마다 `##` 섹션으로 실측 결과·결정·변경 파일·
  검증·남은 작업을 적습니다. 커밋 표의 해시는 rebase 뒤에 바뀌므로 push 후에 맞춥니다.
- 새 문서를 추가하면 `docs/README.md` 또는 `docs/platforms/README.md`의 목록에도 넣습니다.

## 커밋

- 형식: `type(scope): 한국어 문장 ...한다` (예: `feat(dotfiles): Spark에 tmuxinator 세션 구성을 추가한다`).
  type은 `feat`, `fix`, `docs`, `chore`, `merge`를 씁니다. 범위는 보통 `dotfiles`, MCP 문서는 `mcp`입니다.
- 관련 없는 변경은 커밋을 나눕니다(예: 여러 플랫폼에 걸친 `.gitignore` 변경과 Spark 설정 추가).
- push가 거부되면 `--force` 없이 `git pull --rebase`로 원격 변경을 합친 뒤 다시 push합니다.
  push하지 않은 로컬 커밋만 rebase합니다.

## 문제 해결 (Troubleshooting)

이 저장소에서 실제로 겪은 문제입니다. 증상으로 찾습니다. 같은 문제를 다시 겪을 때만 한 줄 추가하고,
원인이 사라지면 지웁니다.

| 증상 | 원인과 처리 |
| :--- | :--- |
| `~/.gitignore`가 연결되지 않음 | Stow 기본 무시 목록에 `.gitignore`가 있음. 패키지의 `.stow-local-ignore`가 이 목록을 대체하므로 필요한 패키지에는 기본 목록에서 `\.gitignore`를 뺀 파일을 둡니다 |
| tmuxinator `root: ~`가 작업 폴더로 안 잡힘 | YAML에서 `~`는 null. `~/`로 씁니다 |
| `tmux send-keys`로 키 바인딩을 시험해도 반응 없음 | `send-keys`는 tmux 키 바인딩을 거치지 않음. 바깥 tmux에 클라이언트를 붙여 키를 보내 확인합니다 |
| nvim 플러그인을 추가하면 저장소가 바뀜 | `~/.config/nvim`이 저장소를 가리켜 `lazy-lock.json`이 변경됨. 의도한 변경인지 확인하고 함께 커밋합니다 |
| bat 테마가 인식되지 않음 | 테마 파일(`themes/*.tmTheme`)을 둔 뒤 `bat cache --build` 필요 |

## 플랫폼별 주의

- **macOS:** 기준 설정입니다. 순수 zsh + Starship(배경색 없는 두 줄, 글자색으로 구분, Catppuccin Mocha) + Homebrew zsh 플러그인(`zsh-autosuggestions`·`zsh-syntax-highlighting`), Homebrew는 `/opt/homebrew`입니다.
- **Ubuntu ARM:** 설치는 `scripts/install.sh --ubuntu`. 셸은 `--shell bash|zsh`로 고릅니다.
- **DGX Spark:** bash 고정(`--shell zsh` 거부), Homebrew는 Linuxbrew입니다. `.bashrc`의 초기화 순서
  (ble.sh `--noattach` → zoxide → starship → `ble-attach`)를 바꾸지 않습니다. Docker·NVIDIA·Tailscale은
  시스템 패키지를 쓰므로 brew로 설치하지 않습니다. GitHub 토큰은 gnome 키링이 잠겨 평문 파일에 저장됩니다
  ([보안 참고](docs/platforms/spark.md)). 이 파일에 접근하지 않습니다.
- **Windows·WSL:** 보관본 위주이며 현재 장비에서 실측하지 않았습니다. 설치 상태를 확인했다고 쓰지 않습니다.
