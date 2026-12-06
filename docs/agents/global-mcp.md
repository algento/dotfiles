# MCP 설정

공통 서버 정의는 [servers.json](../../platform-configs/macos/agents/.agents/mcp/servers.json),
설치 출처와 관측 버전은 [sources.json](../../platform-configs/macos/agents/.agents/mcp/sources.json)에
둡니다. 적용·백업·복구 명령은 [에이전트 설정 관리](global-management.md)를 따릅니다.

## 관리 범위

현재 공통 명세의 서버는 DEVONthink·Raindrop·Zotero입니다. `sync-agents`는
Codex·Claude Code·Antigravity의 stdio 서버 설정을 지원합니다. 실제 적용 대상과
활성 여부는 명세의 `targets`와 `enabled`가 결정합니다.

명세에는 실행 명령·인자와 인증 파일의 위치를 기록합니다. `${HOME}`은 배포 도구가
대상 홈으로 치환하며 다른 셸 표현을 임의로 확장하지 않습니다. `auth_file`은
전제 조건 검사에 쓰는 참조입니다. 인증 내용을 설정에 복사하지 않습니다.
앱별 실행 차이는 `target_overrides`로 표현합니다.

| 에이전트 | 설정 위치 |
| :--- | :--- |
| Codex | 로컬 실파일 `~/.codex/config.toml`의 `mcp_servers` |
| Claude Code | 로컬 실파일 `~/.claude.json`의 최상위 `mcpServers` |
| Antigravity | 관리 원본을 가리키는 `~/.gemini/config/mcp_config.json`의 `mcpServers` |

명세에 없는 앱 전용 서버는 보존합니다. 기존 서버 항목을 사용자가 바꾼 경우에는
계획에 충돌로 나타나므로 먼저 비교합니다. `check`는 실행 파일과 인증 파일의
존재·권한 등 전제 조건을 확인하지만 서버를 실행하지 않습니다.

## 서버 설치와 갱신

이 저장소는 공통 실행 정의를 배포합니다. 외부 서버 코드를 모두 포함하거나
`sync-agents` 실행 시 바이너리를 설치하는 구조는 아닙니다. 실행 파일과 인증은
먼저 준비하고, 서버를 갱신할 때는 출처 기록의 버전·설치 방법·확인 한계도 갱신합니다.
과거에 관측한 버전을 현재 버전으로 표시하지 않습니다.

Zotero의 Antigravity 실행에는 [호환 스크립트](../../scripts/mcp-legacy-stdio)가
연결되어 있습니다. 명세의 앱별 실행 인자를 확인하세요. 이 스크립트는 초기화 전
구형 `server/discover` 요청을 처리하고 나머지 표준 통신을 기존 서버로 전달합니다.
서버 바이너리 자체를 교체하지 않습니다.

## 검증 범위

설정 일치, 프로토콜 연결, 앱의 도구 발견, 실제 서비스 작업을 구분합니다.

```bash
# 설정 일치와 전제 조건 검사
uv run --script scripts/sync-agents check

# 저장소 루트에서 전체 격리 테스트. 실제 계정 데이터나 서버를 사용하지 않습니다.
uv run --with tomlkit==0.13.3 --with mcp==2.3.0 python -B \
  -m unittest discover -s scripts/tests

# 선택적으로 실제 서버의 initialize·tools/list만 확인합니다.
uv run --script scripts/tests/verify_mcp_connection.py
```

마지막 명령은 기본적으로 Antigravity의 MCP 설정을 읽고 세 서버를 실행합니다.
계정 데이터 도구를 호출하지 않으며 실제 앱의 재로딩을 대신하지 않습니다.
서버 연결 검사를 하려는 경우에만 실행합니다. SDK 버전과 실행 환경이 다를 때의
실패는 서버 연결 실패와 구분하여 기록합니다.

전체 테스트는 위 명령으로 의존성을 지정해 실행합니다. 다른 프로젝트의
가상환경이나 의존성을 준비하지 않은 `python3`로 실행한 결과와 구분합니다.
검증 스크립트의 SDK 선언을 바꾸면 전체 테스트 명령의 버전도 함께 맞춥니다.

2026-12-06에는 Python 3.11.15·`mcp 2.3.0`·Pydantic 2.14.4에서 전체 테스트
41개가 통과했습니다. wiki 가상환경의 `mcp 1.27.2`에서는 같은 초기화 회귀
테스트가 필드 이름 차이로 실패했습니다. 2.3.0은 `protocol_version`·`server_info`를,
1.27.2는 `protocolVersion`·`serverInfo`를 모델 필드로 사용합니다. 선언된 SDK에서
테스트와 검증 함수가 모두 통과하므로 코드는 유지하고 실행 환경을 맞췄습니다.
이 결과는 격리 테스트이며 실제 서버 연결이나 앱의 설정 반영 검증은 아닙니다.

2026-10의 앱별 검증 결과와 호환 처리 근거는 [문서 이력](../archive/README.md)에
보존했습니다. 이 문서 개정에서는 해당 연결 검사를 다시 실행하지 않았습니다.
