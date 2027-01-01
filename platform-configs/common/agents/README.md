# platform-configs/common/agents — AI 에이전트 설정 (stow 패키지)

여러 AI 에이전트(Claude Code / Codex / Gemini·Antigravity)의 **재현 가능한 설정만** dotfiles로
버전 관리하고, 인증 토큰·세션 히스토리·캐시 등 민감/런타임 데이터는 **원천 제외**한다.

## 사용 문서

- [에이전트 설정 관리](../../../docs/agents/global-management.md): Stow 연결, 관리 항목 병합, 적용·백업·복구.
- [MCP 설정](../../../docs/agents/global-mcp.md): 실행 명세·인증 참조와 연결 검사의 범위.
- [공유 스킬 관리](../../../docs/agents/shared-skills.md): 공용 원본·선택·갱신·연결 검사.
- [과거 문서 이력](../../../docs/archive/README.md): 당시 계획·스킬 이관·인수인계·검증 결과.

현재 사용법과 과거 기록의 구분은 [문서 안내](../../../docs/README.md)를 따릅니다.

## 적용

```bash
# 저장소 루트에서 실행 (프로필별 예시: macos, linux-desktop, wsl, spark)
bash scripts/setup.sh profile macos --package agents
```

`~/.claude`·`~/.codex`·`~/.gemini`는 이미 런타임 파일이 있는 실디렉토리이므로, stow는
디렉토리를 통째 링크(folding)하지 않고 아래 파일만 개별 심링크한다.

## 관리 대상

| 경로 | 내용 |
| :--- | :--- |
| `.claude/statusline-command.sh` | Claude Code·Antigravity CLI 공용 상태줄 스크립트 (세션·git·모델·effort·컨텍스트·한도/쿼터) |
| `.gemini/config/mcp_config.json` | Antigravity 전역 DEVONthink·Raindrop·Zotero MCP |
| `.agents/skills/` | 공유 스킬 원본. Codex·Antigravity는 전체 경로 참조, Claude는 개별 스킬 링크 |
| `.agents/.skill-lock.json` | 스킬 잠금 메타 |
| `.agents/mcp/servers.json`, `sources.json` | 공통 MCP 실행 정의·출처 기록 |
| `.agents/settings/manifest.json` | Codex·Claude 이식 가능 사용자 설정 정본 (`sync-agents`로 병합 배포) |

현재 스킬 목록은 공용 폴더와 `sync-agents check`로 확인한다. 직접 제작
`raindrop-zotero`는 본문·결과 스키마를 포함한 dotfiles 물리 원본이며,
`raindrop-devonthink`는 해당 볼트의 로컬 관리 대상이다. 외부 원본 준비 조건과
배포 제외 기준은 공유 스킬 관리 문서를 따른다.

## MCP·스킬·사용자 설정 배포

실행 정의 변경은 `.agents/mcp/servers.json`, 이식 가능한 Codex·Claude 사용자 설정 변경은 `.agents/settings/manifest.json`에서 시작한다. 저장소 루트의 `scripts/sync-agents`가 MCP·Claude 스킬 링크·Codex/Claude 관리 설정의 검사·계획·적용·복구를 제공하며 Python 3.11 이상과 `uv`가 필요하다. 사용법·관리 범위는 [전역 관리 방안](../../../docs/agents/global-management.md)의 배포 도구 계약을 따른다. 로컬 상태·백업과 계정 파일은 Git 밖에 둔다.

## 제외 (절대 커밋 금지 — `.gitignore` 안전망 등록)

- `~/.codex/config.toml`과 `~/.claude/settings.json`은 앱이 실행 중 런타임 상태(`projects`, `hooks.state`, `tui.model_availability_nux`, `marketplaces`, `autoMode`, `hooks` 등)를 함께 기록하는 파일이다. Git과 Stow 직접 링크에서 제외하고 로컬 실파일로 유지하며, 이식 가능한 사용자 설정 키만 `.agents/settings/manifest.json`에서 `sync-agents`로 병합한다.
- `~/.gemini/trusted_hooks.json`은 머신별 훅 신뢰 기록이다. Git과 Stow 배포에서 제외하고 로컬 실파일로 유지한다.
- 기존 심링크를 전환할 때는 내용을 보존한 로컬 실파일로 먼저 바꾼다. `~/.gemini/config/hooks.json`의 훅 정의는 이 제외 대상에 포함하지 않는다.
- 패키지의 `.stow-local-ignore`는 기존 Stow 기본 제외 항목과 위 로컬 실파일 제외를 함께 유지한다.

- `~/.codex/auth.json`, `*.sqlite*` (인증·로컬 DB)
- `~/.gemini/oauth_creds.json`, `google_accounts.json` (OAuth 자격증명)
- `~/.claude/projects/`, `sessions/`, `history.jsonl`, `*.sqlite` (대화 히스토리·세션)
- 각종 `cache/`, `tmp/`, `antigravity*/`, `config/projects/` (런타임·머신별 상태)

## 주의

일부 도구는 설정 저장 시 atomic write(임시파일→rename)로 심링크를 실파일로 대체할 수 있다.
설정이 dotfiles에서 분리된 듯하면 내용을 비교·보존한 뒤 `stow -R -t ~ agents`로 재링크한다.
Stow는 절대 경로 심링크를 관리 링크로 인정하지 않는다. 수동으로 연결할 때도 같은 원본을 가리키는 상대 링크를 사용하고, 설정 일치 검사와 Stow 시뮬레이션을 각각 확인한다. [적용·복구 안내](../../../docs/agents/global-management.md)를 참조한다.
