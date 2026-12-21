# Lazydocker (macOS 기본 키맵)

| 항목 | 기준 |
| :--- | :--- |
| 확인 버전 | 2026-12-21 `0.25.2` |
| 설정 원본 | `platform-configs/macos/lazydocker/.config/lazydocker/config.yml` (빈 파일) |
| 적용 위치 | `~/.config/lazydocker/config.yml` (Stow `lazydocker` 패키지) |
| 저장소 설정 | 키맵 재정의 없음 |
| 실행 | `lazydocker`. Compose 프로젝트는 해당 디렉터리에서 실행 |

기본 키는 Prefix 없이 입력합니다. 동일한 키도 선택한 패널에 따라 대상이 달라집니다.
표는 [공식 기본 키맵](https://github.com/jesseduffield/lazydocker/blob/master/docs/keybindings/Keybindings_en.md)과
[키 바인딩 구현](https://github.com/jesseduffield/lazydocker/blob/master/pkg/gui/keybindings.go)을 기준으로 정리했습니다.
출처는 `master`이므로 설치 버전과 차이가 있으면 앱 안의 `?` 메뉴를 우선합니다.

## 이동 · 보기

| 키 | 동작 |
| :--- | :--- |
| `?` / `x` | 현재 패널의 조작 메뉴 |
| `q` / `Ctrl+c`, `Esc` | 종료 / 뒤로 |
| `j` / `k`, `↓` / `↑` | 아래 / 위 항목 |
| `h` / `l`, `Tab` / `Shift+Tab` | 사이드 패널 이동 |
| `1` / `2` / `3` | Project / Services / Containers |
| `4` / `5` / `6` | Images / Volumes / Networks |
| `Enter` / `Esc` | 메인 패널 진입 / 돌아오기 |
| `[` / `]` | 이전 / 다음 상세 탭 |
| `/` | 목록 필터 |
| `J` / `K`, `Ctrl+d` / `Ctrl+u` | 메인 패널 아래 / 위 스크롤 |
| `+` / `_` | 다음 / 이전 화면 크기 모드 |

## 대상별 조작

| 패널 | 키 | 동작 |
| :--- | :--- | :--- |
| Containers | `m` / `E` / `a` | 로그 / 셸 실행 / attach |
| Containers | `e` | 중지된 컨테이너 표시 토글 |
| Containers | `s` / `r` / `p` | 중지 / 재시작 / pause |
| Containers | `d` | 제거 메뉴 |
| Services | `u` / `S` | 서비스 up / start |
| Services | `s` / `r` / `p` | 중지 / 재시작 / pause |
| Services | `m` / `E` | 로그 / 셸 실행 |
| Services | `U` / `D` | Compose 프로젝트 up / down |
| Services | `R` / `d` | 재시작 옵션 / 컨테이너 제거 메뉴 |
| Images / Volumes / Networks | `d` | 선택 대상 제거 메뉴 |
| 대상 목록 | `c` / `b` | 사전 정의 명령 / 일괄 명령 메뉴 |
| Project | `e` | 설정 편집 |

이번에는 버전과 기본 설정 출력만 실행했습니다. Docker 연결과 각 키의 실제 동작은 미검증이며,
컨테이너·서비스·볼륨 상태를 바꾸는 조작은 실행하지 않았습니다.

[앱 목록](README.md) · [macOS 플랫폼 안내](../platforms/macos.md)
