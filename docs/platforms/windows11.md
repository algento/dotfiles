# Windows 11

코드 개발은 [WSL](wsl.md)에서 하고, Windows 네이티브 환경은 Windows용 그래픽스 실습과 WSL 접속(터미널·VS Code)에 씁니다.
VS Code·Git·AutoHotkey 설정은 `scripts/windows.ps1`로 복사해 맞춥니다. 2026-12-28에 장비에 적용해 `status`가 모두 `same`임을 확인했습니다. VS Code Settings Sync는 끈 상태입니다.

## Platform config

| 설정 | 원본 — `platform-configs/windows11/` 기준 | 적용 방법 | 현재 관리 상태 |
| :--- | :--- | :--- | :--- |
| VS Code | `vscode/settings.json` | `windows.ps1 apply` → `%APPDATA%\Code\User\` | macOS 설정 기준. 2026-12-28 적용 |
| Git | `git/.gitconfig`, `git/.gitignore` | `windows.ps1 apply` → 홈 | 인증·사내 서버와 저장소와 다른 계정은 `~/.gitconfig.local`. 2026-12-28 적용 |
| AutoHotkey | `autohotkey/win2mac.ahk` | `windows.ps1 apply` → `문서\AutoHotkey\`, 시작 프로그램 등록 | 2026-12-28 적용 |
| Alacritty | `alacritty/alacritty.yml`, `alacritty.toml`, `themes/` | 앱 버전에 맞는 형식·사용자 설정 경로를 확인해 수동 적용 | 설정·테마 보관본 |
| WezTerm | `wezterm/.wezterm.lua` | `windows.ps1 apply` → 홈 | WSL Ubuntu로 바로 접속. 2026-12-28 적용 |
| Windows Terminal | `windows-terminal/settings.json` | `windows.ps1 apply` | 2026-12-28 장비 설정을 저장 |
| Windows Terminal 옛 보관본 | `windows_terminal_settings.json` | 적용 대상 아님 | 이전 설정 |
| PowerToys | `powertoys/` | `windows.ps1 apply` 뒤 PowerToys 재시작 | 전체 켜기 목록과 모듈 3개 |
| 탐색기 | `explorer/explorer.reg` | `reg import` 뒤 탐색기 재시작 | 확장자·숨김 파일 표시 |
| VS Code 확장 | `vscode/extensions.list` | 아래 명령 | 설치 확장과 WSL 확장 선언 |
| 앱 목록 | `packages/winget.json`, `packages/choco.config` | 아래 명령 | 선언. 새 장비 설치는 미확인 |
| 터미널 참고 설정 | `references/terminal-settings.json` | 위 설정과 비교하여 필요한 항목 선택 | 별도 참고본, 자동 병합 없음 |
| Visual Studio | `references/CHERNOVS.vssettings` | 앱의 설정 가져오기 기능으로 선택 적용 | 참고 설정 |
| CMake | `references/cmake_example.bat` | 대상 프로젝트 경로·빌드 옵션 확인 후 사용 | 실행 예제, 홈 설정 아님 |

```powershell
powershell -ExecutionPolicy Bypass -File scripts\windows.ps1 status
```

```powershell
powershell -ExecutionPolicy Bypass -File scripts\windows.ps1 apply -DryRun
```

- `apply`는 달라지는 기존 파일을 `~/.dotfiles-backup/<시각>/`에 복사한 뒤 덮어씁니다. `-DryRun`을 빼면 적용합니다.
- `.gitconfig` 적용 전에 저장소에 없는 값(credential 등)과 저장소와 다른 계정을 `~/.gitconfig.local`로 옮깁니다.
- `backup`(장비 → 저장소)은 토큰·개인 키·사용자 경로·credential 섹션이 있는 파일을 거부합니다. 모든 비밀값을 잡는 검사는 아니므로 커밋 전에 diff를 확인합니다.
- VS Code 설정은 [macOS 보관본](../../app-configs/vscode/settings.json)을 기준으로, 글꼴·외부 터미널은 현재 macOS 선언(JetBrainsMono Nerd Font, Ghostty)을 따릅니다.
  Windows 경로(cmake·clangd·Python)는 WSL 창에 섞이지 않도록 적지 않고 확장의 자동 감지에 맡깁니다(자동 감지 동작은 미확인).
  MSVC용 `--query-driver`는 그래픽스 실습 프로젝트의 `.vscode/settings.json`에 둡니다.

### AutoHotkey (macOS 방식 단축키)

| 입력 | 동작 |
| :--- | :--- |
| 왼쪽 Shift 단독 | 막음. 왼쪽 Shift + Space는 한/영 전환 |
| Alt + X·C·V·S·A·Z·W·F·H·N | Ctrl + 같은 키 (Alt + Shift + Z는 Ctrl + Y, Shift + F·H·N은 Ctrl + Shift 조합) |
| Alt + Q / Alt + R | Alt + F4 / Ctrl + F5 |
| Alt + ←·→ | Home·End (Shift + →는 선택, Shift + ←는 현재 선택하지 않음) |

1. AutoHotkey v2를 설치합니다(`winget install AutoHotkey.AutoHotkey`).
2. `windows.ps1 apply`가 스크립트를 복사하고, `win2mac*.lnk` 시작 바로가기가 없으면 `.ahk`를 가리키는 바로가기를 만듭니다.
3. 새 장비에서는 복사한 `win2mac.ahk`를 한 번 실행하거나 다시 로그인합니다.

현재 장비의 시작 바로가기는 컴파일한 `win2mac.exe`를 실행합니다. 스크립트를 고치면 Ahk2Exe로 다시 컴파일해야 반영됩니다.
exe는 저장소에 넣지 않습니다.

### WezTerm

모양(글꼴 12pt, 불투명도 90%, 80×20, Catppuccin Mocha, 제목 표시줄 탭)과 단축키는 Windows Terminal에 맞춥니다.
최신 빌드를 쓰므로 winget 목록에 넣지 않고 [공식 설치 안내](https://wezterm.org/install/windows.html)의 nightly 설치 파일로 설치합니다.

| 입력 | 동작 |
| :--- | :--- |
| 새 창·탭 | WSL `Ubuntu-24.04`의 홈에서 시작 (Windows Terminal의 기본 PowerShell과 다름) |
| Ctrl + Shift + 1·2·3 | PowerShell·CMD·Ubuntu 새 탭 |
| Ctrl + Alt + 1~9 | 해당 탭으로 이동 |
| Ctrl + C / Ctrl + V, 오른쪽 클릭 | 선택이 있으면 복사 / 붙여넣기 |
| Ctrl + Shift + F / P | 찾기 / 명령 팔레트 |
| Alt + Shift + D, `+`, `_` | 자동·좌우·상하 분할 |
| Alt + 방향키, Alt + Shift + 방향키 | 창 이동, 크기 조절 |
| Ctrl + Shift + W | 창 닫기 |

`win2mac.ahk`가 Alt + ←·→를 Home·End로 바꾸므로 좌우 이동은 Ctrl + Shift + ←·→를 씁니다.
PowerShell 탭은 관리자 권한으로 열리지 않습니다. Ctrl + S는 tmux prefix라 지정하지 않았습니다.

### 에이전트 CLI

```powershell
powershell -ExecutionPolicy Bypass -File scripts\windows-install.ps1 -DryRun
```

| 항목 | 동작 (`-DryRun`을 빼면 적용) |
| :--- | :--- |
| CLI 3종 | 없을 때만 공식 설치 스크립트 실행 (원격 스크립트를 내려받아 실행) |
| `jq` | 없으면 winget으로 설치. 상태줄에 필요 |
| PATH | 사용자 PATH에 `~/.local/bin`이 없으면 추가 (`claude`) |
| Claude 상태줄 | 공용 `statusline-command.sh`를 `~/.claude/`에 LF로 복사 |
| Claude `settings.json` | `theme`·`statusLine` 중 없는 키만 추가. 기존 값과 권한 설정은 건드리지 않음 |

로그인은 각 CLI에서 직접 합니다. MCP·스킬 병합(`sync-agents`)은 Windows를 지원하지 않고,
Codex·Antigravity의 설정 파일은 이 스크립트가 바꾸지 않습니다.

### 새 장비 설치

앱을 설치하고 한 번씩 실행한 뒤 `windows.ps1 apply`를 실행합니다. 설치되지 않았거나 실행한 적 없는 앱의 설정은 건너뜁니다.
아래 명령은 저장소 루트에서 실행하며, choco는 관리자 PowerShell이 필요합니다.

```powershell
winget import -i platform-configs\windows11\packages\winget.json
```

```powershell
choco install platform-configs\windows11\packages\choco.config
```

```powershell
Get-Content platform-configs\windows11\vscode\extensions.list | ForEach-Object { code --install-extension $_ }
```

```powershell
reg import platform-configs\windows11\explorer\explorer.reg
```

- 패키지 목록에서는 런타임, 제조사 유틸리티, Windows 기본 앱을 뺐고 winget에 있는 앱은 choco에 다시 적지 않았습니다.
- Windows Terminal의 PowerShell 프로필은 관리자 권한(`elevate`)으로 열리도록 되어 있습니다.

이 폴더는 홈 구조의 Stow 패키지가 아니며 `setup.sh platform windows11`도 지원하지 않습니다.
원본을 홈에 통째 연결하지 않습니다. 앱 버전과 실제 대상 경로는 적용할 Windows 장비에서 확인해야 합니다.

## Install

| 설치 대상 | 이 저장소의 설치 방법 | 설치 상태 근거 |
| :--- | :--- | :--- |
| delta | `winget install dandavison.delta` | 2026-12-28 설치(0.25.0). `.gitconfig`의 pager이므로 `apply` 전에 설치 |
| WezTerm | 공식 GitHub 릴리스의 `WezTerm-nightly-setup.exe` | 2026-12-28 설치(`20261223-231546-5bd1a6af`), SHA-256 확인 |
| Claude Code·Codex CLI·Antigravity CLI | `scripts/windows-install.ps1`(각 공식 설치 스크립트) | 2026-12-28 확인: Codex `0.180.0`, `agy 1.6.4`, `claude.exe`는 `~/.local/bin` |
| herdr 앱 | 공식 설치 스크립트(아래 명령), winget·choco 목록에는 없음 | 2026-12-28 `herdr-app 0.1.21` 확인. `%LOCALAPPDATA%\Programs\herdr-app`·`herdr-core` |
| Alacritty·Windows Terminal | 전용 설치 스크립트 없음. 앱 설치 후 위 설정 선택 적용 | 설정 파일 존재만 확인, 설치 여부 미확인 |
| Visual Studio·CMake | 전용 설치 스크립트 없음. 참고 파일만 보관 | 설치 버전·실행 결과 미확인 |
| WSL·Ubuntu 배포판 | Windows 측 설치 자동화 없음 | [WSL 안내](wsl.md)에 Linux 안의 구성 별도 정리 |

herdr 앱은 원격 스크립트를 바로 실행하는 방식이므로 새 장비에서는 직접 실행합니다.
macOS·Linux의 `brew "herdr"`(CLI)와는 다른 설치물입니다.

```powershell
powershell -c "irm https://releases.herdr.dev/app/install.ps1 | iex"
```

`scripts/install.sh`는 Windows 네이티브 설치를 지원하지 않습니다. 설정 보관본의 존재를
앱 설치 완료로 표시하지 않습니다. 설치·설정 가져오기·복구는 실제 Windows 환경에서 별도 확인합니다.

[플랫폼 목록](README.md) · [원본 폴더](../../platform-configs/windows11/)
