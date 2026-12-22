# AeroSpace (macOS 창 관리자)

- **원본 경로:** `platform-configs/macos/aerospace/.config/aerospace/aerospace.toml`
- **적용 위치:** `~/.config/aerospace/aerospace.toml` (GNU Stow `aerospace` 패키지)
- **확인 버전:** 2026-12-22, AeroSpace CLI·서버 `0.22.2-Beta`, macOS arm64

`⌥`는 Mac의 Option 키이며 설정 파일에는 `alt`로 적습니다. `⇧`는 Shift입니다.
방향 키 `h`, `j`, `k`, `l`은 각각 왼쪽, 아래, 위, 오른쪽입니다.

---

## 1. 주요 설정 요약

- **시작 및 레이아웃:** 로그인 시 자동 시작, 기본 `tiles` 레이아웃(`auto` 방향), `accordion-padding = 20`, 창 간격 `inner/outer = 5px`
- **포커스·새 창:** 모니터 전환 시 마우스가 해당 화면 중앙 부근으로 이동합니다. 새 창 감지 콜백에는 `split opposite`가 들어 있으며, 공식 문서상 컨테이너 평탄화가 켜진 구성에서는 `split`이 레이아웃에 영향을 주지 않습니다. [공식 split 명령](https://nikitabobko.github.io/AeroSpace/commands#split)

---

## 2. 키맵 (`aerospace.toml`)

### Main 모드

평소에는 `main` 모드를 사용합니다. `⌥`로 창이나 워크스페이스에 포커스를 옮기고, `⇧`를 함께 누르면 창을 보냅니다.

| 키 | 동작 |
| :--- | :--- |
| `⌥` + `h/j/k/l` | 해당 방향 창으로 포커스 이동 |
| `⌥⇧` + `h/j/k/l` | 현재 창을 해당 방향으로 이동 |
| `⌥` + `1–9` | 해당 [워크스페이스](#3-워크스페이스-및-앱-자동-배치)로 전환 |
| `⌥⇧` + `1–9` | 현재 창을 해당 워크스페이스로 보냄 |
| `⌥Tab` | 현재와 직전 워크스페이스를 번갈아 방문 |
| `⌥⇧Tab` | 현재 워크스페이스 전체를 다음 모니터로 이동. 마지막 모니터에서는 처음으로 순환 |
| `⌥/` | `tiles`로 전환. 이미 `tiles`이면 가로·세로 방향 전환 |
| `⌥,` | `accordion`으로 전환. 이미 `accordion`이면 가로·세로 방향 전환 |
| `⌥⇧f` | 포커스한 창의 AeroSpace 전체화면 토글 |
| `⌥t` / `⌥o` / `⌥v` | Ghostty / Obsidian / VS Code 열기 |
| `⌥r` | Resize 모드 진입 |
| `⌥⇧;` | Service 모드 진입 |
| `⌥⇧r` | 설정 다시 불러오기 |

예를 들어 현재 창을 `3.code`로 보내려면 `⌥⇧3`을 누릅니다. 보낸 창도 바로 보려면 이어서 `⌥3`을 누릅니다. [공식 창 이동 명령](https://nikitabobko.github.io/AeroSpace/commands#move-node-to-workspace)

### Resize 모드

`⌥r`을 누른 뒤 아래 키를 반복해서 쓸 수 있습니다. `Esc` 또는 `Enter`로 `main`에 돌아옵니다.

| 키 | 동작 |
| :--- | :--- |
| `h` / `l` | 너비 `-50` / `+50` |
| `j` / `k` | 높이 `+50` / `-50` |
| `b` | 현재 워크스페이스의 창 크기를 균등하게 맞춤 (`balance-sizes`) |

### Service 모드

`⌥⇧;`를 누른 뒤 다음 키를 누릅니다. 등록된 동작에는 `main`으로 돌아오는 명령이 포함되어 있습니다.

| 키 | 동작 |
| :--- | :--- |
| `Esc` | 설정을 다시 불러오고 `main` 복귀 |
| `r` | 현재 워크스페이스의 중첩 타일 컨테이너를 펼치기 (`flatten-workspace-tree`) |
| `f` | 플로팅 ↔ 타일링 전환 |
| `Backspace` | 현재 워크스페이스에서 포커스한 창을 제외한 나머지 창 닫기 |
| `⌥⇧` + `h/j/k/l` | 현재 창을 해당 방향의 창 또는 컨테이너와 같은 컨테이너에 묶기 (`join-with`) |

### 설치 기본값과 macOS 설정의 차이

| 항목 | AeroSpace `0.22.2-Beta` 설치 기본값 | 이 Mac |
| :--- | :--- | :--- |
| 워크스페이스 | `⌥1–9`와 문자 키로 숫자·문자 워크스페이스 선택 | `⌥1–9`로 `1.work`부터 `9.media`까지 선택. `⌥` + `t/o/v`는 앱 실행에 사용 |
| 크기 조절 | `⌥-` / `⌥=` | `⌥r`로 Resize 모드에 들어가 `h/j/k/l` 사용 |
| `⌥⇧f` / `⌥⇧r` | 창을 `F` / `R` 워크스페이스로 이동 | 전체화면 / 설정 다시 불러오기 |

설치 앱의 `Contents/Resources/default-config.toml`과 현재 서버의 등록 키를 대조했습니다. [공식 모드 안내](https://nikitabobko.github.io/AeroSpace/guide#binding-modes) · [공식 명령 안내](https://nikitabobko.github.io/AeroSpace/commands)

---

## 3. 워크스페이스 및 앱 자동 배치

`config-version = 2`에서는 아래 아홉 워크스페이스를 `persistent-workspaces`에 명시해, 창이 없고 화면에 표시되지 않을 때도 유지합니다. [공식 설정 버전 안내](https://nikitabobko.github.io/AeroSpace/guide#config-version)

| 번호 | 워크스페이스 | 자동 배치 앱 |
| :--- | :--- | :--- |
| `1` | `1.work` | (수동 배치) |
| `2` | `2.note` | Obsidian |
| `3` | `3.code` | (수동 배치) |
| `4` | `4.research` | Zotero, DEVONthink |
| `5` | `5.develop` | (수동 배치) |
| `6` | `6.book` | 리디북스, 밀리의 서재 |
| `7` | `7.prod` | TickTick, 캘린더, 미리 알림, Mail |
| `8` | `8.etc` | VMware Fusion |
| `9` | `9.media` | Brave, PikPak, Apple Music |

- **플로팅(Floating) 고정 앱:** Finder, 시스템 설정, 암호, 키체인, 활성 상태 보기, 메모, 사진, 미리보기, 계산기, App Store, Sublime Text, Lemon, Karabiner, Docker Desktop, 앱 이름에 `test_`가 포함된 앱의 창

## 4. 창 네 개를 좌우 아코디언으로 배치

왼쪽 열에는 A와 B, 오른쪽 열에는 C와 D를 둡니다. 각 열에서 포커스한 창이 앞에 보이고 나머지 창은 뒤에 겹칩니다. 처음에는 A와 C를 각 열의 앞에 둡니다. [AeroSpace 아코디언 레이아웃](https://nikitabobko.github.io/AeroSpace/guide#layouts)

| 왼쪽 열 | 오른쪽 열 |
| :--- | :--- |
| A 앞 · B 뒤 | C 앞 · D 뒤 |

같은 워크스페이스에서 타일 창 네 개를 왼쪽부터 `A · B · C · D` 순으로 한 줄에 놓고 시작합니다. 기존 그룹을 모두 풀고 시작하려면 `⌥⇧;` → `r`을 누릅니다. 그다음 `⌥/`로 가로 타일이 되도록 맞추고, 필요한 경우 `⌥⇧h` / `⌥⇧l`로 창 순서를 바꿉니다. `→`는 앞 키 조합을 놓은 뒤 다음 키를 누르라는 뜻입니다.

1. **왼쪽 열 만들기.** A에 포커스를 두고 `⌥⇧;` → `⌥⇧l`을 누릅니다. Service 모드의 `join-with right`로 A와 B가 세로 타일로 묶이고, Main 모드로 돌아옵니다.
2. **오른쪽 열 만들기.** `⌥l`로 C에 포커스를 옮기고 `⌥⇧;` → `⌥⇧l`을 누릅니다. C와 D가 세로 타일로 묶입니다.
3. **오른쪽 열을 겹치기.** C에 포커스를 둔 채 `⌥,`를 한 번 누릅니다. 세로 방향을 유지한 채 아코디언으로 바뀝니다.
4. **왼쪽 열을 겹치기.** `⌥h`로 왼쪽 열에 가서 A에 포커스를 둡니다. `⌥,`를 한 번 누르면 왼쪽 열도 세로 아코디언이 됩니다.

완성 후 `⌥j` / `⌥k`로 같은 열에서 앞에 보일 창을 바꾸고, `⌥h` / `⌥l`로 열 사이를 이동합니다. 이미 아코디언인 열에서 `⌥,`를 다시 누르면 가로·세로 방향이 바뀝니다. 두 열을 모두 풀려면 `⌥⇧;` → `r`을 누릅니다. [창 묶기](https://nikitabobko.github.io/AeroSpace/commands#join-with) · [레이아웃 전환](https://nikitabobko.github.io/AeroSpace/commands#layout)

## 5. 현재 모드와 등록 키 확인

```bash
aerospace config --config-path
aerospace list-modes --current
aerospace config --get mode.main.binding --keys
aerospace config --get mode.resize.binding --keys
aerospace config --get mode.service.binding --keys
```

`⌥+숫자`가 반응하지 않으면 먼저 현재 모드가 `main`인지 확인합니다. `aerospace trigger-binding --mode main alt-2`는 등록된 명령을 호출해 `2.note`로 전환합니다. 실제 `⌥2` 입력이 AeroSpace에 전달되는지는 키보드에서 따로 확인합니다. [공식 바인딩 실행 명령](https://nikitabobko.github.io/AeroSpace/commands#trigger-binding)

[앱 목록](README.md) · [macOS 플랫폼 안내](../platforms/macos.md)
