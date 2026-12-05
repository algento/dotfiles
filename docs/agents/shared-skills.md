# 공유 스킬 관리

공용 원본은 [agents 패키지의 스킬 폴더](../../platform-configs/macos/agents/.agents/skills/)에
둡니다. 외부 설치 도구가 남긴 출처·버전·해시는
[설치 기록](../../platform-configs/macos/agents/.agents/.skill-lock.json)을 확인합니다.
직접 제작한 스킬은 Git 이력과 각 스킬의 메타데이터로 관리합니다.

## 원본과 연결

`scripts/setup.sh platform macos --package agents`로 `~/.agents/skills`를
공용 원본에 연결합니다. `sync-agents`는 이 홈 경로의 스킬을 기준으로 Claude의
`~/.claude/skills/`에 개별 상대 링크를 생성·비교합니다. 같은 이름의 다른 원본이
있으면 교체하지 않고 충돌로 보고합니다. 비관리 스킬은 보존합니다.

Codex는 공용 사용자 스킬 경로를 사용합니다. 기존 Antigravity 연결도 같은 원본을
참조합니다. Hermes의 프로필별 `skills.external_dirs` 설정은 별도 관리이며,
`sync-agents`가 프로필을 생성하거나 갱신하지 않습니다.
파일이 존재하는 것과 각 앱이 스킬을 발견하고 실행하는 것은 별도로 확인합니다.

스킬은 `SKILL.md`와 보조 스크립트·참조 파일 전체가 배포 단위입니다. 외부
체크아웃을 가리키는 스킬은 해당 원본과 의존성을 먼저 준비해야 합니다.
특히 Understand Anything은 외부 체크아웃을 참조하므로 이 저장소를 clone하는 것만으로
전체 실행 환경이 준비되지는 않습니다.

## 선택과 갱신

- 여러 프로젝트에서 재사용할 스킬만 공용 경로에 둡니다. 특정 볼트·강의·프로젝트에 결합된 스킬은 해당 프로젝트에서 관리합니다.
- 직접 제작 `raindrop-zotero`의 공용 원본은 dotfiles에 있습니다. `raindrop-devonthink`와 볼트 운영 스킬은 해당 볼트의 로컬 관리 대상입니다.
- 외부 원본은 사용할 커밋·출처를 확인하고 임시 위치에서 비교한 뒤 선택한 스킬만 반영합니다.
- 원본·설치 기록·에이전트 링크를 먼저 백업하고, 이름 변경·보조 파일·의존성을 함께 확인합니다.
- 공용 원본을 갱신한 뒤 `sync-agents plan`으로 Claude 링크의 추가·변경·제거·충돌을 검토합니다.
- 설치 기록은 외부 설치 도구의 메타데이터입니다. 아래 선택 기준을 자동 집행하는 차단 목록은 아닙니다.

## 공용 배포에서 제외한 항목

기존 선택 기준을 유지합니다. 이 표는 과거 분류에 따른 배포 범위를 기록하며,
외부 원본의 최신 제공 여부를 재조사한 목록은 아닙니다. 새 버전의 이름과 제공 여부는
실제 갱신할 때 확인합니다.

| 스킬 | 공용 배포에서 제외한 이유와 처리 |
| :--- | :--- |
| `obsidian-vault` | 제작자의 개인 vault 경로에 결합. 공용 `obsidian-cli` 사용 |
| `edit-article` | 원본에서 개인용으로 분리한 항목. 필요한 `writing-*` 검토 |
| `ubiquitous-language` | 기존 분류에서 `domain-modeling`으로 통합 |
| `design-an-interface` | 기존 분류에서 `codebase-design`으로 통합 |
| `qa` | 기존 분류에서 `triage`·`to-tickets`로 통합 |
| `request-refactor-plan` | 기존 분류에서 `to-spec`·`improve-codebase-architecture`로 통합 |
| `resolving-merge-conflicts` | 별도 공용 스킬로 설치하지 않음 |
| `scaffold-exercises` | AI Hero 강의 전용 |
| `migrate-to-shoehorn` | 특정 TypeScript 프로젝트 전용 |
| `setup-pre-commit` | Husky·lint-staged를 쓰는 JS/TS 프로젝트 범위 |
| `git-guardrails-claude-code` | 필요한 Claude 전용 범위에서 선택 |
| `magma-support` | `dandacompany` 강의 실습용 프로필 범위 |

현재 설치 이름과 수량은 공용 폴더와 `sync-agents check` 결과로 확인합니다.
2026-10의 설치 목록·커밋·이름 변경·검증 결과는 [문서 이력](../archive/README.md)에
보존했습니다. 오래된 설치 수량을 현재 상태로 사용하지 않습니다.

## 검사와 복구

```bash
uv run --script scripts/sync-agents check
uv run --script scripts/sync-agents plan --output /tmp/skills-plan.json
```

계획에는 MCP·사용자 설정도 함께 포함되므로 전체 변경 범위를 확인합니다.
적용·복구는 [에이전트 설정 관리](global-management.md)의 명령을 사용합니다.

`sync-agents restore`는 해당 적용에서 바꾼 설정·링크를 복구합니다. 외부 설치 도구로
수정한 스킬 본문이나 외부 체크아웃까지 되돌리는 명령은 아닙니다. 원본 갱신의 복구는
갱신 전 백업·커밋을 별도 위치에서 비교한 뒤 수행합니다.
