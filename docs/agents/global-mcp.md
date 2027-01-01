# MCP 설정

공통 서버 정의는 [servers.json](../../platform-configs/common/agents/.agents/mcp/servers.json),
설치 출처와 관측 버전은 [sources.json](../../platform-configs/common/agents/.agents/mcp/sources.json)에
둡니다. 적용·백업·복구 명령은 [에이전트 설정 관리](global-management.md)를 따릅니다.

## 관리 범위

공통 명세에는 DEVONthink·Raindrop·Zotero·Google Drive·Gemini Notebook을 등록합니다. `sync-agents`는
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

## Google Drive와 Gemini Notebook

두 서버는 [공용 실행 파일](../../platform-configs/common/agents/.agents/mcp/google-readonly.py)로
Google의 공식 REST API를 호출합니다. 에이전트는 로컬 표준 입출력(stdio)으로 연결하고,
실행 파일이 Google OAuth 액세스 토큰을 갱신합니다. Codex의 Google Drive 플러그인은
Docs·Sheets·Slides를 다룰 때 함께 사용할 수 있습니다.

| 서버 | 제공 도구 | OAuth 권한 | 로컬 로그인 파일 |
| :--- | :--- | :--- | :--- |
| Google Drive | `search_drive_files`로 파일명 접두어 또는 MIME 유형 검색. 제목·링크·수정 시각 조회 | `drive.metadata.readonly` | `~/.config/sejong-mcp/google-drive-authorized-user.json` |
| Google Drive 본문 | `read_drive_document`로 Google Docs 본문 읽기. `download_drive_file`로 저장 파일 내려받기 | `drive.readonly` | `~/.config/sejong-mcp/google-drive-readonly-authorized-user.json` |
| Gemini Notebook | `find_notebooks`로 제목 검색. `list_notebook_sources`로 출처 제목과 원본 링크 조회 | `notebook.readonly` | `~/.config/sejong-wiki/gemini-notebook/authorized-user.json` |

Drive 본문 읽기와 다운로드는 별도의 권한이 필요합니다. Notebook 검색은 제목에
한정되며 출처 중에는 API가 원본 URL을 제공하지 않는 항목도 있습니다.
[Drive 파일 목록](https://developers.google.com/workspace/drive/api/reference/rest/v3/files/list) ·
[Notebook 인증](https://developers.google.com/notebook/docs/authentication)

### Drive 본문 읽기와 다운로드

Drive 파일을 찾은 뒤 결과의 `id`를 `google-drive-content` 서버의 도구에
넘깁니다. Google Docs는 `read_drive_document`로 일반 텍스트를 읽습니다. 응답에
`next_offset`이 있으면 다음 호출의 `offset`에 넣습니다. PDF 등 Drive에
저장한 파일은 `download_drive_file`로 50 MiB까지 내려받고 로컬 경로를 받습니다.
다운로드는 `~/.local/state/sejong-mcp/drive-downloads/` 아래에 권한 `0600`으로
저장됩니다. 다운로드 도구는 파일 내용을 에이전트 응답에 넣지 않습니다.
[Drive 내보내기](https://developers.google.com/workspace/drive/api/reference/rest/v3/files/export) ·
[Drive 다운로드](https://developers.google.com/workspace/drive/api/guides/manage-downloads)

본문 도구의 토큰이 필요하거나 만료되면 **Google 인증 플랫폼 → 데이터 액세스**에
`https://www.googleapis.com/auth/drive.readonly`을 등록한 뒤 기존 데스크톱
클라이언트 JSON으로 다시 로그인합니다.

```bash
"$HOME/.local/bin/uv" run --script "$HOME/.agents/mcp/google-readonly.py" google-drive-content \
  --credentials "$HOME/.config/sejong-mcp/google-drive-readonly-authorized-user.json" \
  --login "$HOME/.config/sejong-wiki/gemini-notebook/oauth-client.json"
```

### 로그인과 복구

1. MCP 명세의 `--project`와 같은 Cloud 프로젝트에서 `drive.googleapis.com`과
   `notebook.googleapis.com`을 켭니다. OAuth 앱이 테스트 중이면 개인 계정을
   테스트 사용자에 추가합니다. 데스크톱 OAuth 클라이언트 JSON은 로컬에 둡니다.
2. [에이전트 설정 관리](global-management.md)의 홈 연결을 적용합니다.
   명세는 GUI에서 셸의 PATH에 의존하지 않도록 `~/.local/bin/uv`를 사용합니다.
   아래 명령에는 내려받은 OAuth 클라이언트 JSON의 실제 경로를 넣습니다.

```bash
oauth_client="$HOME/.config/sejong-wiki/gemini-notebook/oauth-client.json"
google_mcp="$HOME/.agents/mcp/google-readonly.py"
"$HOME/.local/bin/uv" run --script "$google_mcp" google-drive \
  --credentials "$HOME/.config/sejong-mcp/google-drive-authorized-user.json" \
  --login "$oauth_client"

# 새 Mac이거나 Notebook 로그인이 만료됐을 때 실행합니다.
"$HOME/.local/bin/uv" run --script "$google_mcp" gemini-notebook \
  --credentials "$HOME/.config/sejong-wiki/gemini-notebook/authorized-user.json" \
  --login "$oauth_client"
```

3. 브라우저에서 자료를 보관한 개인 계정으로 각각 동의합니다. 토큰 파일은 권한
   `0600`으로 로컬에 저장됩니다. 테스트 중인 OAuth 앱의 새로 고침 토큰이
   만료되면 해당 서비스의 로그인 명령을 다시 실행합니다.
   [Google 토큰 만료 조건](https://developers.google.com/identity/protocols/oauth2#expiration)
4. `sync-agents --mcp-only plan`에서 세 앱에 공용 서버를 추가하는 항목을 확인합니다.
   적용과 확인에도 같은 `--mcp-only` 옵션을 사용합니다.
   앱의 새 세션에서 Drive 파일 하나를 검색하고, Notebook 하나를 찾아 출처를 열어 봅니다.
   기존 Codex 플러그인과 구분해 Drive 조회에는 `google-drive` MCP를 지정합니다.

### Gemini Notebook 읽기·쓰기 권한

노트북 생성과 출처 추가에는 `https://www.googleapis.com/auth/notebook` 권한이
필요합니다. Google 인증 플랫폼의 **데이터 액세스**에 범위를 추가한 뒤, 로컬에서
그 범위를 요청하는 새 OAuth 동의를 받습니다. Cloud 콘솔에 저장한 범위는 기존
토큰에 자동으로 반영되지 않습니다. [Notebook 인증](https://developers.google.com/notebook/docs/authentication)

개인 계정의 설정과 명령은 sejong-wiki의
`projects/knowledge-base-improvement/docs/google-integrations-setup.md`에서 관리합니다.
쓰기 토큰은 `authorized-user-write.json`에 별도로 저장합니다. 현재 공용 MCP와
위의 `--login` 명령은 읽기 전용입니다. 에이전트의 생성·출처 추가에는
쓰기 권한을 사용하는 도구 연결이 별도로 필요합니다.
[공식 Notebook MCP 도구](https://developers.google.com/notebook/docs/mcp#available_mcp_tools)

### Antigravity CLI

`agy mcp list`에서 `google-drive`와 `gemini-notebook`이 활성화됐는지 확인합니다.
대화형 세션에서 이 도구의 사용을 요청하면 앱의 권한 설정에 따라 승인 창이 뜹니다.
`agy --print`는 승인 창을 띄울 수 없습니다. 자동 실행에 검색 도구가 필요하면
해당 실행에만 필요한 권한을 `--settings`로 넘깁니다.

```bash
agy --settings='{"permissions":{"allow":["mcp(google-drive/search_drive_files)","mcp(gemini-notebook/find_notebooks)"]}}' \
  --print='두 MCP로 __mcp_connection_probe__를 검색하고 결과 수만 알려주세요.'
```

출처 목록 자동 조회가 필요한 실행에는 `mcp(gemini-notebook/list_notebook_sources)`를
추가합니다.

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
