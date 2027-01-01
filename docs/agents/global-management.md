# 에이전트 설정 관리

에이전트 설정 원본은 `platform-configs/common/agents/`에 있습니다.
홈 구조의 파일 연결은 Stow가, 기존 사용자 파일에 관리 항목을 병합하는 작업은
`scripts/sync-agents`가 맡습니다. 명령은 저장소 루트에서 실행합니다.

## 관리 경계

| 대상 | 관리 책임 |
| :--- | :--- |
| 직접 관리하는 공용 스킬·MCP | dotfiles에서 원본·출처·버전과 배포·검사·복구를 관리 |
| 외부 원본을 가리키는 공용 스킬 | dotfiles에서 참조·준비 조건을 관리하고 외부 체크아웃을 별도로 준비 |
| 특정 볼트의 경로·규칙·작업 흐름에 의존하는 스킬·MCP | 해당 볼트에서 관리 |
| 앱·플러그인·시스템이 제공하는 스킬·연결 | 원래 공급 주체의 설치·갱신·활성화 방식 유지 |
| 인증 정보·계정 상태·세션·캐시 | 각 머신의 로컬 영역에 보관 |

분류 기준은 도구 이름보다 볼트에 대한 의존성입니다. 예를 들어 DEVONthink MCP
실행 정의는 공용으로 관리할 수 있지만, 특정 Inbox와 볼트 Capture 절차를 엮는
스킬은 해당 볼트에 둡니다. 공용 원본 관리와 앱·프로필별 활성화는 구분합니다.

각 프로젝트의 MCP 등록에는 그 프로젝트 전용 항목을 둡니다. 공용 등록과 중복될 때는
실행 정의와 인증 참조의 차이를 확인하고, 전역 등록의 존재·사용 여부를 검증한 뒤
프로젝트 중복을 정리합니다. 프로젝트의 권한 정책과 전용 연결은 함께 보존합니다.

## 원본과 배포 대상

| 원본 | 역할 |
| :--- | :--- |
| [agents 패키지](../../platform-configs/common/agents/README.md) | 홈에 연결할 파일과 Stow 제외 규칙 |
| [공용 스킬](../../platform-configs/common/agents/.agents/skills/) | 공유하는 스킬의 전체 본문과 보조 파일 또는 외부 원본 링크 |
| [스킬 설치 기록](../../platform-configs/common/agents/.agents/.skill-lock.json) | 외부 설치 도구가 남긴 출처·커밋·설치 메타데이터 |
| [MCP 명세](../../platform-configs/common/agents/.agents/mcp/servers.json) | 서버 실행 정의·적용 에이전트·인증 참조 |
| [MCP 출처](../../platform-configs/common/agents/.agents/mcp/sources.json) | 설치 방식·관측 버전·확인 한계 |
| [사용자 설정 명세](../../platform-configs/common/agents/.agents/settings/manifest.json) | Codex·Claude에서 병합할 `keys`·`tables` |

`sync-agents`가 지원하는 범위는 Codex·Claude Code·Antigravity의 stdio MCP,
Claude의 공용 스킬별 링크, Codex·Claude의 사용자 설정입니다. Hermes 프로필과
에이전트별 이벤트·훅 배포는 이 명령의 자동 관리 대상에 포함되지 않습니다.

| 대상 | 처리 |
| :--- | :--- |
| `~/.codex/config.toml` | 로컬 실파일에 MCP와 명세의 사용자 설정만 병합 |
| `~/.claude.json` | 로컬 실파일의 최상위 `mcpServers` 관리 항목만 병합 |
| `~/.claude/settings.json` | 로컬 실파일에 명세의 사용자 설정만 병합 |
| `~/.gemini/config/mcp_config.json` | 관리 원본을 가리키는 링크를 확인하고 MCP 항목 병합 |
| `~/.claude/skills/` | `~/.agents/skills/`의 스킬별 상대 링크 관리 |

Codex·Claude의 설정 전체를 Stow로 연결하지 않습니다. 앱이 쓰는 프로젝트·계정·
런타임 항목과 관리할 사용자 설정이 같은 파일에 있기 때문입니다. 명세 밖의 항목은
보존하며, MCP 키는 사용자 설정 명세가 아닌 MCP 명세에서 관리합니다.

## 홈에 원본 연결

```bash
bash scripts/setup.sh profile macos --package agents --dry-run
bash scripts/setup.sh profile macos --package agents
```

대상 홈 디렉터리는 존재해야 합니다. 기존 실파일이나 다른 원본의 링크와 충돌하면
중단하므로 먼저 내용을 비교합니다. 앱이 기존 링크를 실파일로 바꿨을 때도 파일을
보존하고 비교한 뒤 연결을 복구합니다. Stow에는 상대 링크를 사용합니다.

패키지의 `.stow-local-ignore`는 Codex·Claude 로컬 실파일과 머신별 훅 신뢰 기록을
제외합니다. 인증·캐시·세션 데이터는 저장소에 넣지 않습니다.

## 관리 항목 검사와 적용

Python 3.11 이상과 uv가 필요합니다. 스크립트에 선언된 `tomlkit==0.13.3`은
uv가 준비합니다. 스킬의 외부 원본과 MCP 실행 파일은 각각 별도로 준비해야 합니다.

```bash
# 파일을 변경하거나 서버를 실행하지 않습니다.
uv run --script scripts/sync-agents check

# 출력 경로는 아직 존재하지 않는 새 파일이어야 합니다.
uv run --script scripts/sync-agents plan --output /tmp/agents-plan.json

# 계획의 대상·관리 키·충돌·전제 조건을 검토한 뒤 실행합니다.
uv run --script scripts/sync-agents apply --plan /tmp/agents-plan.json
uv run --script scripts/sync-agents check
```

`plan`은 추가·변경·이관·제거·충돌을 표시합니다. `apply`는 원본·대상·이전 관리
상태의 해시를 다시 비교하므로 계획 후 상태가 바뀌면 새 계획이 필요합니다.
사용자가 관리 항목을 별도로 바꿨거나 같은 이름의 다른 스킬 원본이 있으면 충돌로
보고합니다. 삭제 후보도 이전에 관리하던 항목으로 한정합니다.

MCP만 배포하려면 하위 명령 앞에 `--mcp-only` 옵션을 붙입니다.
이 옵션을 쓰면 사용자 설정이나 스킬 링크의 변경 계획을 만들지 않습니다.
검사·계획·적용에 같은 옵션을 사용합니다.

사용자 설정은 `keys`·`tables` 단위로 병합합니다. Claude 스킬은 개별 링크로
관리하여 비관리 스킬과 공존합니다. 이 명령은 외부 스킬을 다운로드하거나 빌드하지
않으며 MCP 서버를 설치·갱신하지도 않습니다.

`check`의 종료 코드는 일치 `0`, 차이·전제 조건 누락 `1`, 잘못된 입력·미지원·
손상된 상태·미복구 작업 `2`입니다. `connection: unverified`는 서버 연결을
검사하지 않았다는 뜻입니다. 설정 일치와 실제 앱의 발견·연결은 별도로 확인합니다.

## 백업과 복구

상태와 적용 백업은 `~/.local/state/sync-agents/`에 둡니다. 디렉터리 권한은
`0700`, 파일은 `0600`입니다. 백업에는 계정·런타임 항목이 함께 포함될 수 있으므로
이 경로의 파일을 저장소에 복사하지 않습니다.

일부 적용 후 실패하면 도구가 출력한 백업 위치를 사용합니다. 복구되지 않은 작업이
있으면 새 검사·계획·적용을 차단합니다.

```bash
uv run --script scripts/sync-agents restore \
  --backup "$HOME/.local/state/sync-agents/backups/<적용 ID>"
```

복구는 현재 파일·링크·상태가 백업 당시 값이나 해당 적용 결과와 일치할 때만 허용합니다.
적용 뒤 사용자가 바꾼 파일을 자동으로 덮어쓰지 않습니다.

## 관련 문서

- [MCP 설정과 연결 검사](global-mcp.md)
- [공유 스킬 선택·갱신·복구](shared-skills.md)
- [과거 계획·이관·검증 기록](../archive/README.md)

현재 사용법은 이 문서와 코드·명세를 기준으로 확인합니다. 프로젝트 일정·승인·
다른 저장소의 변경 계획은 `dev-env-management` 프로젝트에서 관리합니다.
