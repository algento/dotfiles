# macos/agents — AI 에이전트 설정 (stow 패키지)

여러 AI 에이전트(Claude Code / Codex / Gemini·Antigravity)의 **재현 가능한 설정만** dotfiles로
버전 관리하고, 인증 토큰·세션 히스토리·캐시 등 민감/런타임 데이터는 **원천 제외**한다.

## 진행 계획

- [최근 세션 기록](../../docs/handoffs/2026-10-05-global-skills-mcp-session.md):
  전역 MCP 등록·공통 정본·배포 구현의 결과, 검증·미커밋 변경 범위와 다음 작업.
- [전역 스킬·MCP 관리 방안](../../docs/agents/global-management.md): 정본을
  추가·이동하거나 배포·차이 검사 도구를 구현할 때 읽는 관리 구조와 전환 기준.
- [전역 MCP 설정](../../docs/agents/global-mcp.md): DEVONthink·Raindrop·Zotero의
  에이전트별 적용 경로, 인증 참조 및 검증 상태.
- [현재 작업 인수인계](../../docs/handoffs/2026-10-05-agent-sync.md): 결정 맥락,
  적용 상태, 검증 한계와 다음 세션의 작업 순서.
- [공유 스킬 관리](../../docs/agents/shared-skills.md): 제작 출처, 설치·제외 목록,
  Matt 스킬 업데이트 및 이름 변경, 프로젝트별 재설치와 복구 기준.
- [스킬 분류·전환 기록](../../docs/plans/2026-10-05-global-skills-preview.md):
  볼트 스킬 8개의 검토 결과, Zotero 글로벌·DEVONthink 로컬 배치와 실제 검증.
- [macOS 에이전트 설정 동기화 계획](../../docs/plans/2026-10-05-macos-agent-sync.md):
  Codex·Claude Code·Antigravity·Hermes `edith`의 공통 스킬·MCP·이벤트 관리.
  현황과 합의 범위, 단계별 완료 기준, 다음 세션 인수인계를 기록한다.

## 적용

```bash
cd ~/Github/docs/dotfiles/macos && stow -t ~ agents
```

`~/.claude`·`~/.codex`·`~/.gemini`는 이미 런타임 파일이 있는 실디렉토리이므로, stow는
디렉토리를 통째 링크(folding)하지 않고 아래 파일만 개별 심링크한다.

## 관리 대상

| 경로 | 내용 |
| :--- | :--- |
| `.claude/CLAUDE.md` | Claude Code 글로벌 지시 |
| `.gemini/settings.json` | Gemini/Antigravity 설정 |
| `.gemini/config/mcp_config.json` | Antigravity 전역 DEVONthink·Raindrop·Zotero MCP |
| `.agents/skills/` | 공유 스킬 원본. Codex·Antigravity는 전체 경로 참조, Claude는 개별 스킬 링크 |
| `.agents/.skill-lock.json` | 스킬 잠금 메타 |
| `.agents/mcp/servers.json`, `sources.json` | 공통 MCP 실행 정의·출처 기록 |
| `.agents/settings/manifest.json` | Codex·Claude 이식 가능 사용자 설정 정본 (`sync-agents`로 병합 배포) |

공통 스킬은 55개다. 직접 제작 `raindrop-zotero`는 본문·결과 스키마를 포함한
dotfiles 물리 원본이며, `raindrop-devonthink`는 `sejong-wiki` 로컬에만 유지한다.
외부 스킬 54개의 설치 기록과 UA 외부 원본 준비 조건은 공유 스킬 관리 문서를 따른다.

## MCP·스킬·사용자 설정 배포

실행 정의 변경은 `.agents/mcp/servers.json`, 이식 가능한 Codex·Claude 사용자 설정 변경은 `.agents/settings/manifest.json`에서 시작한다. 저장소 루트의 `scripts/sync-agents`가 MCP·Claude 스킬 링크·Codex/Claude 관리 설정의 검사·계획·적용·복구를 제공하며 Python 3.11 이상과 `uv`가 필요하다. 사용법·관리 범위는 [전역 관리 방안](../../docs/agents/global-management.md)의 배포 도구 계약을 따른다. 로컬 상태·백업과 계정 파일은 Git 밖에 둔다.

## 제외 (절대 커밋 금지 — `.gitignore` 안전망 등록)

- `~/.codex/config.toml`과 `~/.claude/settings.json`은 앱이 실행 중 런타임 상태(`projects`, `hooks.state`, `tui`, `marketplaces`, `autoMode`, `hooks` 등)를 함께 기록하는 파일이다. Git과 Stow 직접 링크에서 제외하고 로컬 실파일로 유지하며, 이식 가능한 사용자 설정 키만 `.agents/settings/manifest.json`에서 `sync-agents`로 병합한다.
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
Stow는 절대 경로 심링크를 관리 링크로 인정하지 않는다. 수동으로 연결할 때도 같은 원본을 가리키는 상대 링크를 사용하고, 설정 일치 검사와 Stow 시뮬레이션을 각각 확인한다. [2026-10-06 충돌 수정 기록](../../docs/agents/global-mcp.md)을 참조한다.
