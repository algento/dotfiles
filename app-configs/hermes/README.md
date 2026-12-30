# Hermes 설정

| 보관본 | 적용 대상 | 저장하는 설정 |
| :--- | :--- | :--- |
| [default.yaml](default.yaml) | `~/.hermes/config.yaml` | 공유 Gateway 다중 프로필, webhook 플랫폼, 활성 플러그인 |
| [edith.yaml](edith.yaml) | `~/.hermes/profiles/edith/config.yaml` | 모델 제공자·기본 모델·위임 모델, 터미널 작업 경로, 공용 스킬 경로, MCP 서버 |

YAML 파일은 관리할 키만 담은 부분 보관본입니다. 기존 `config.yaml`의 다른 설정이 사라지므로
`scripts/setup.sh app`으로 직접 복사하지 말고, Hermes 설치와 `edith` 프로필 생성·복구를 마친 뒤
`scripts/sync-hermes`로 관리 키만 병합합니다.

```bash
# 현재 장비의 Hermes 설정과 비교합니다 (파일을 변경하지 않습니다).
uv run --script scripts/sync-hermes check

# 변경될 항목을 먼저 확인합니다.
uv run --script scripts/sync-hermes apply --dry-run

# 관리 키만 병합합니다 (기존 파일은 ~/.dotfiles-backup/hermes/에 백업합니다).
uv run --script scripts/sync-hermes apply
```

특정 프로필만 검사·적용하려면 `--profile default` 또는 `--profile edith`를 지정합니다.
`${HOME}/`로 시작하는 경로 값(예: `mcp_servers.zotero.command`)은 적용할 때 현재 홈 디렉터리로
확장합니다.

macOS에서 Gateway를 처음 백그라운드 서비스로 등록할 때는 `hermes -p default gateway install`을
실행합니다. `hermes -p default gateway status`로 서비스 상태를 확인하고, `hermes -p edith`로
채팅을 엽니다.

인증은 장비마다 Hermes에서 설정합니다. `.env`, 인증 파일, 세션, 캐시와 LaunchAgent의 로컬 경로는
저장소 밖에서 관리합니다.
