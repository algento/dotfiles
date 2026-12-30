# 문서 안내

이 폴더에는 dotfiles의 설정 원본, 적용 명령, 복구 방법과 수동 설정 가이드를 둡니다.
처음 설정을 적용할 때는 [저장소 README](../README.md)부터 읽습니다.

## 현재 사용법

| 문서 | 읽는 때 |
| :--- | :--- |
| [플랫폼별 설정](platforms/README.md) | macOS·Ubuntu ARM·Windows 11·WSL·DGX Spark의 설정 위치와 적용 범위를 확인할 때 |
| [앱별 설정 · 키맵](apps/README.md) | macOS 기준 Neovim·tmux·Herdr·Lazygit·Lazydocker·Yazi·Kitty·Ghostty·AeroSpace의 설정과 기본·커스텀 키맵을 찾아볼 때 |
| [에이전트 설정 관리](agents/global-management.md) | Stow와 관리 항목 병합의 역할, 적용·복구 명령을 확인할 때 |
| [MCP 설정](agents/global-mcp.md) | 서버 명세·출처·인증 참조와 연결 검사 범위를 확인할 때 |
| [공유 스킬 관리](agents/shared-skills.md) | 공용 원본·에이전트 연결·선택 설치·갱신 기준을 확인할 때 |

플랫폼 문서는 `platform-configs/`의 플랫폼 이름과 대응합니다. 각 문서는
**Platform config**와 **Install** 표로 설정·적용 경로와 설치 방법을 요약합니다.
DGX Spark는 [구성 요약](platforms/spark.md)과 [수동 설정 상세 기록](platforms/references/spark-setup.md)을
연결했습니다. 설치 선언과 실제 검증·관측 결과를 구분합니다.

## 작업 로그

저장소 루트의 `logs/`에 장비별 작업 기록을 `{플랫폼}-YYYY-MM-DD.md` 이름으로 둡니다.
제목은 파일 이름과 같고, 작업 단위마다 `##` 섹션으로 실측 결과·결정·변경 파일·검증·
남은 작업을 적습니다. 기록 내용은 작성 시점 기준이며, 현재 절차는 위 사용법 문서를 따릅니다.

| 로그 | 내용 |
| :--- | :--- |
| [macos-2026-12-30](../logs/macos-2026-12-30.md) | Claude Code 상태줄 잔여율 표시, Hermes 설정 보관본과 `sync-hermes` 병합 스크립트 추가 |
| [macos-2026-12-21](../logs/macos-2026-12-21.md) | Neovim Rust 안내, macOS 문서 범위 명시, tmux·Herdr·Lazygit·Lazydocker 기본 키맵 |
| [spark-2026-12-06](../logs/spark-2026-12-06.md) | DGX Spark 설정 실측, Stow 패키지 적용, 설치 스크립트 셸 분기, Rust 설치 |

## 과거 기록

[문서 이력](archive/README.md)에 2026-10 에이전트 설정 작업의 계획·변경 미리보기·
인수인계와 당시 안내 문서를 보존했습니다. 기록에 적힌 미완료 태스크, 파일 경로,
버전과 검증 결과는 그 작성 시점의 정보입니다. 현재 실행 절차는 위 사용법을 따릅니다.

기존 `docs/plans/`·`docs/handoffs/`는 이력 폴더로 이동했습니다. 여기에는 dotfiles
구현뿐 아니라 `sejong-wiki`의 스킬 이관, 프로젝트 정리, 승인·작업 진행 내역이 함께
담겨 있었습니다. 현재 작업 일정과 체크포인트는 별도의 `dev-env-management`
프로젝트에서 관리합니다.

## 문서를 추가할 때

- 저장소 사용자에게 필요한 설치·적용·복구 설명은 해당 사용법 문서에 적습니다.
- 원본 경로와 명령은 현재 코드와 대조하며, 실제로 실행하지 않은 검증은 구분합니다.
- 장비에서 진행한 작업 기록은 `logs/{플랫폼}-YYYY-MM-DD.md`로 남기고 위 로그 표에 추가합니다.
- 지난 변경의 판단 근거와 관측 결과는 날짜를 붙여 `archive/`에 둡니다.
- 다른 저장소의 작업 계획·승인·세션 인수인계는 그 프로젝트에서 관리합니다.
- 인증 값·계정 상태·대화 기록과 로컬 백업 파일은 문서에 복사하지 않습니다.
