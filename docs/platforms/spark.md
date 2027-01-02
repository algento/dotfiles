# DGX Spark

DGX Spark(aarch64, DGX OS 7 · Ubuntu 24.04, Bash) 장비의 구성 요약입니다.
4계층 프로필(`os/linux → common → profiles/spark`, `desktop/` 제외)을 2027-01-01 실장비에 적용했습니다.
Ghostty·kitty는 프로필과 별도로 공용 `desktop/` 설정을 연결합니다
(`stow -d platform-configs/desktop -t ~ --no-folding ghostty kitty`). Spark 전용 Ghostty 값(단일 인스턴스, 창을 닫아도 상주)은
저장소 밖 `~/.config/ghostty/local.conf`에 둡니다. 아래 "기존 실측 기록"은 2026-12-06 레거시 구성의 기록입니다.
명령·로그·문제 해결 과정은 [수동 설정 상세 기록](references/spark-setup.md)에 보존했습니다.

## Platform config

### 4계층 프로필 기준 (2027-01-01 실장비 적용)

| 설정 | 원본 — `platform-configs/` 기준 | 적용 위치·방법 | 주요 구성 |
| :--- | :--- | :--- | :--- |
| 셸 | `os/linux/shell/` (`.bash_profile`, `.bashrc`, `.inputrc`), `common/shell/`, `profiles/spark/shell/` | 홈과 `~/.config/shell/`에 Stow 연결 (`--no-folding`) | Linuxbrew·bob·`~/.local/bin` PATH, `ISAAC_ROS_WS`, ble.sh `--noattach` → zoxide → Starship → `ble-attach` 순서 유지 |
| 프롬프트 | `common/starship/.config/starship.toml` | `~/.config/starship.toml`에 Stow 연결 | Starship 배경색 없는 두 줄, 글자색으로 구분 (Catppuccin Mocha, 전 플랫폼 통일) |
| Git·tmux | `common/git/`, `os/linux/git/`, `common/tmux/` | 홈과 `~/.config/git/`에 Stow 연결 | 공통 Git + Linuxbrew `gh` 자격증명, 공통 tmux (`C-s`, Catppuccin Mocha, TPM) |
| Neovim | `os/linux/nvim/.config/nvim/` | `~/.config/nvim/`에 Stow 연결 | LazyVim starter + `vim-tmux-navigator` + 동적 `clangd` 감지(arm64 Linuxbrew `llvm` 자동 사용) |
| CLI·편집 | `common/{bat,editor,lazygit,lazydocker,yazi,agents}` | 각 `~/.config/<도구>/`·홈에 연결 | `bat` Catppuccin Mocha, `.markdownlint-cli2.yaml`, `lazygit`·`lazydocker`·`yazi`·공용 에이전트 설정. GUI 패키지(`desktop/`)는 제외 |
| 로캘·세션 | `profiles/spark/locale/.pam_environment`, `profiles/spark/tmuxinator/` | `~/.pam_environment`, `~/.config/tmuxinator/`에 연결 | `en_US.UTF-8` / `ko_KR.UTF-8` 로캘, tmuxinator 세션 4개(`dotfiles`·`3dgs-lab`·`monitor`·`labs`) |

```bash
# 4계층 프로필 적용 (충돌 시뮬레이션 후 실행)
bash scripts/setup.sh profile spark --dry-run
bash scripts/setup.sh profile spark
```

#### 저장소를 갱신한 뒤 다시 적용

이미 연결된 파일은 `git pull`만으로 바뀝니다. 새로 추가된 파일은 아래 명령으로 연결합니다. kitty는 프로필에 포함되지 않아 따로 연결합니다.

```bash
git pull
bash scripts/setup.sh profile spark --dry-run                    # 충돌 확인
bash scripts/setup.sh profile spark
stow -n -v -d platform-configs/desktop -t ~ --no-folding kitty   # 충돌 확인
stow -d platform-configs/desktop -t ~ --no-folding kitty
tmux source-file ~/.tmux.conf                                    # tmux가 켜져 있을 때
```

kitty와 bash는 새로 열어야 반영됩니다.

#### 여러 줄 명령 입력 (`.blerc`)

| 키 | 동작 |
| :--- | :--- |
| `Enter` | 완성된 명령은 실행, 덜 끝난 명령(`for`, 닫지 않은 따옴표)은 줄바꿈 |
| `Alt+Enter` | 항상 줄바꿈 |

ble.sh 기본 실행 키인 `C-j`는 tmux의 `vim-tmux-navigator`가 패널 이동으로 가로채므로 쓰지 않습니다.

#### 기존 레거시 Spark 장비에서 4계층으로 전환하는 절차

1. 저장소를 최신화합니다: `git pull`
2. 기존 `platform-configs/spark/` 링크를 해제합니다(먼저 `--simulate`로 확인):
   `stow -d platform-configs/spark -t ~ -D home bat lazygit nvim starship tmuxinator yazi`
   (기존에 `ghostty`·`kitty`를 연결해 두었다면 필요에 따라 `stow -D`로 함께 정리)
3. `bash scripts/setup.sh profile spark --dry-run`으로 충돌이 없는지 확인한 뒤 `bash scripts/setup.sh profile spark`를 실행합니다.
4. `bat cache --build`를 실행하고 새 로그인 셸(`bash -l`)에서 Starship·ble.sh·`ISAAC_ROS_WS`·`nvim --headless "+qa"`를 확인합니다.

### 기존 실측 기록 (레거시 `platform-configs/spark/`)

`platform-configs/spark/`의 Stow 패키지입니다. `scripts/lib/paths.sh`는
`/etc/dgx-release`의 `DGX_NAME="DGX Spark"`로 이 장비를 판별해 bootstrap에서 `spark`를 고릅니다.

| 패키지 | 적용 위치 | 설정 내용 |
| :--- | :--- | :--- |
| `home` | `~/.bashrc` | Ubuntu 기본 `.bashrc`에 추가: 대화형 검사 앞에서 Linuxbrew·bob Neovim·`~/.local/bin` PATH(중복 없이)와 `ISAAC_ROS_WS` 설정·`EDITOR`/`VISUAL=nvim` → ble.sh `--noattach` 로드 → 끝에서 zoxide·yazi 래퍼 `y`·Starship 초기화 뒤 `ble-attach` |
| `home` | `~/.bash_profile` | 로그인 셸(ssh)에서 `.bashrc` 로드 |
| `home` | `~/.inputrc` | 대소문자 무시 완성, 메뉴 완성·Shift-Tab 역순, ↑↓ 접두사 히스토리 검색 |
| `home` | `~/.tmux.conf` | macOS 설정 기반: prefix `C-s`, vi 키, 창·패널 번호 1부터, 상단 catppuccin-mocha 상태줄(디렉터리·시각·CPU·RAM), TPM 플러그인(sensible·vim-tmux-navigator·cpu·resurrect·continuum). macOS의 `/bin/zsh` 고정과 tmuxifier는 제외 |
| `home` | `~/.pam_environment` | 기본 언어 `en_US.UTF-8`, 숫자·시간·통화 등 지역 형식은 `ko_KR.UTF-8`, 용지 a4 |
| `home` | `~/.gitconfig`, `~/.gitignore` | macOS 설정 기반: 전역 git 기본값(histogram diff·`autoSetupRemote`·`rebase.autoStash`·`rerere` 등), delta pager(side-by-side), git-lfs, 사용자 이름·이메일, gh credential helper(Linuxbrew 경로). `[oh-my-zsh]` 섹션 제외. `.gitignore`는 전역 제외 목록(`core.excludesfile`) |
| `home` | `~/.editorconfig` | macOS와 같은 들여쓰기 규칙 |
| `home` | `.stow-local-ignore` | Stow 기본 무시 목록에서 `\.gitignore`만 뺀 목록. 기본값이면 `~/.gitignore`가 연결되지 않음 |
| `lazygit` | `~/.config/lazygit/config.yml` | `editPreset: nvim` |
| `bat` | `~/.config/bat/` | 테마 `Catppuccin Mocha`. 테마 파일(`themes/*.tmTheme`)은 [catppuccin/bat](https://github.com/catppuccin/bat)에서 받은 것이고, 새로 연결한 뒤 `bat cache --build` 필요 |
| `starship` | `~/.config/starship.toml` | 한 줄 프롬프트. `format`으로 모듈 순서를 고정(사용자·호스트·경로·git·python·rust·c·cmake·docker·소요 시간·작업·종료 코드). Catppuccin Mocha 팔레트, Nerd Font 글리프 사용, `package` 숨김, 경로 3단계 축약(저장소 안에서도 전체 경로), 3초 이상 걸린 명령만 소요 시간 표시, 실패 시 종료 코드 표시 |
| `ghostty` | `~/.config/ghostty/config` | GTK 단일 인스턴스, 마지막 창을 닫아도 프로세스 유지. 글꼴은 macOS 설정을 따름: JetBrainsMono Nerd Font + Noto Sans CJK KR, 14pt, 셀 너비 -6%, 합자(calt·liga·dlig). `config.ghostty`(0바이트)가 같이 있으나 영향 없음 |
| `home`(마크다운 린트) | `~/.markdownlint-cli2.yaml` | markdownlint 전역 규칙: MD013(줄 길이)·MD033(HTML)·MD041·MD060 끔, MD024는 같은 부모 아래만. 린터는 Brewfile의 `markdownlint-cli2` |
| `kitty` | `~/.config/kitty/kitty.conf` | 글꼴만 macOS 설정에서 가져옴: JetBrainsMono Nerd Font 14pt, `modify_font cell_width 94%`(kitty 0.32.2·0.51.1에서 파싱 확인). 테마·창·키 매핑은 적용하지 않음 |
| `nvim` | `~/.config/nvim/` | [LazyVim starter](https://github.com/LazyVim/starter) + `vim-tmux-navigator`(macOS와 같은 파일, `C-h/j/k/l`로 nvim 창과 tmux 패널을 이어서 이동). `lazy-lock.json`으로 플러그인 버전 고정. 마크다운은 `lang.markdown` extra를 쓰되 `render-markdown`을 macOS와 같은 설정(제목 아이콘·테두리, 코드 블록 `full`)으로 두고, 린트·포맷터에 `~/.markdownlint-cli2.yaml`을 `--config`로 넘김(`lua/plugins/markdown.lua`). 키맵은 macOS 설정과 정렬: harpoon·outline·mini.surround(`ys`/`ds`/`cs`)·nvim-ufo·Rust 키·sidekick(`ai.sidekick` extra)·blink `super-tab`을 `lua/plugins/`에 추가하고 나머지 키는 `lua/config/keymaps.lua`에 둠. 대응표는 [nvim 키맵 문서](../apps/nvim.md) 3-1절 |
| `yazi` | `~/.config/yazi/` | macOS 설정 기반: catppuccin-mocha, full-border·smart-enter·bookmarks·compress 플러그인, 크기·수정시각 linemode. Linux용으로 `archive` opener를 `unix`로 확장. 셸 래퍼 `y`·`EDITOR=nvim`은 `home`의 `.bashrc` |
| `tmuxinator` | `~/.config/tmuxinator/` | 세션 4개: `dotfiles`(nvim·lazygit·셸), `3dgs-lab`(nvim·uv venv 셸·GPU/btop), `monitor`(btop·nvidia-smi·lazydocker), `labs`(`~/workspaces` 실험 폴더별 창). `tmuxinator start <이름>` |

```bash
bash scripts/setup.sh platform spark --dry-run
bash scripts/setup.sh platform spark --package home --package starship
```

처음 적용할 때는 장비의 기존 실파일과 충돌합니다. 원본과 비교한 뒤 기존 파일을 백업·삭제하고
다시 실행합니다. `~/.config/nvim`은 LazyVim starter의 git clone이므로 폴더째 백업 후 적용합니다.
2026-12-06 적용 시 기존 파일은 장비의 `~/.dotfiles-backup/spark-20261206/`에 보관했습니다.
`~/.profile`은 Ubuntu 기본 파일이며 `.bash_profile`이 있어 Bash 로그인 셸에서는 읽히지 않습니다.

저장소 밖에 남은 장비 설정입니다.

| 설정 | 장비의 설정 위치 | 설정 내용·적용 방법 | 상태 |
| :--- | :--- | :--- | :--- |
| ble.sh | `~/.local/share/blesh/` | 외부 저장소를 clone·make하여 설치. 로드는 `home` 패키지의 `.bashrc` | 수동 설치 |
| bob | `~/.local/share/bob/`, `/usr/local/bin/nvim` | Neovim `0.12.0` 선택. `/usr/local/bin/nvim`은 bob 실행 파일로의 링크 | 수동 구성 |
| GitHub 인증 | `~/.config/gh/hosts.yml` | gh 토큰은 **평문 파일**에 저장(아래 보안 참고). git의 credential helper 설정은 `home` 패키지의 `.gitconfig` | 미관리 |
| Neovim LSP 서버(clangd·rust-analyzer) | `/home/linuxbrew/.linuxbrew/bin/clangd`(brew `llvm` 23.1.8), `~/.cargo/bin/rust-analyzer`(rustup 컴포넌트 1.100.1) | Mason에 arm64용 clangd가 없어 `Brewfile.spark`의 `llvm`을 쓰고 `lua/plugins/lsp.lua`에서 `clangd = { mason = false }`로 직접 활성화. rust-analyzer는 `rust.sh`의 `rustup component add rust-analyzer`. C++·Rust 버퍼에서 서버 연결 확인 | 스크립트 관리 |
| tmux 플러그인(TPM) | `~/.tmux/plugins/` | `core.sh`가 TPM을 clone하고 `post_setup.sh`가 플러그인을 설치(수동은 tmux에서 `C-s I`) | 스크립트 관리 |
| btop·lazydocker | `~/.config/btop/`, `~/.config/lazydocker/` | btop은 자동 생성 설정, lazydocker는 장비에 있는 설정 | 미관리 |
| Isaac ROS | `~/workspaces/isaac_ros-dev/` | 경로는 `.bashrc`의 `ISAAC_ROS_WS` | 수동 구성 |
| RustDesk | `~/.config/rustdesk/`, `rustdesk.service` | 공식 deb·systemd 서비스·X11·직접 접속 구성 | 상세 기록에 설정·재부팅 점검 보존 |
| 로그인 화면 | `/etc/gdm3/custom.conf` | X11 세션·자동 로그인 설정 | 장비의 원격 화면 공유 구성 |
| Isaac Sim 스트리밍 | 컨테이너 실행 인자·환경변수 | 호스트 주소·시그널·미디어 포트 지정, 웹 뷰어 컨테이너와 연결 | 실행 예시·포트·실패 원인 기록 |

### 보안 참고: GitHub 토큰 평문 저장

`gh auth login` 시 "Authentication credentials saved in plain text" 경고가 나옵니다. 의도한 구성입니다.

- **원인:** GDM 자동 로그인이라 로그인 비밀번호가 입력되지 않아 gnome 로그인 키링이 잠긴 채로 남습니다
  (`org.freedesktop.Secret.Collection.Locked = true`). gh는 잠긴 키링에 쓰지 못해 `~/.config/gh/hosts.yml`에 저장합니다.
- **위험:** 이 사용자 권한으로 파일을 읽을 수 있는 프로세스·사람은 토큰을 얻습니다. gh OAuth 토큰은 `repo`·`gist`·`read:org`
  범위라 계정의 모든 저장소에 쓸 수 있습니다. 장비 디스크·백업이 유출되거나, 이 계정에서 실행한 스크립트·패키지(빌드 스크립트,
  npm·pip 설치, AI 에이전트 도구 호출 등)가 파일을 읽으면 노출됩니다. 자동 로그인이므로 장비에 물리적으로 접근한 사람도 같습니다.
- **선택 이유:** SSH 에이전트 포워딩(장비에 비밀값 없음)도 시험했으나, 포워딩 없이 접속한 세션·tmux 재접속 세션에서
  push할 수 없어 원격 위주 사용에 맞지 않았습니다.
- **완화 조치:**
  - `~/.config/gh`는 700, `hosts.yml`은 600으로 유지합니다.
  - `~/.config/gh/`는 dotfiles·백업 대상에 넣지 않습니다.
  - 노출이 의심되면 GitHub **Settings → Applications → Authorized OAuth Apps → GitHub CLI**에서 폐기하거나
    Spark에서 `gh auth logout`(서버 토큰도 폐기)을 실행한 뒤 다시 로그인합니다.
  - 더 줄이려면 저장소·권한·만료를 제한한 fine-grained PAT를 `gh auth login --with-token`으로 사용합니다.
- **대안:** 자동 로그인을 끄면 로그인 시 키링이 풀려 gh가 키링에 저장합니다. 단 RustDesk 원격 화면은
  재부팅 후 로그인 전까지 쓸 수 없게 됩니다.

## Install

| 설치 대상 | 설치·구성 방법 | 기록된 버전·상태 |
| :--- | :--- | :--- |
| 시스템·빌드 기본 | apt로 업데이트·로케일·build-essential·procps·curl·file·Git 준비 | 수동 실행 기록 |
| Homebrew | Linuxbrew 설치 후 `/home/linuxbrew/.linuxbrew/`를 셸에서 초기화 | 설치·사용 기록 |
| CLI | brew로 yazi·lazygit·lazydocker·tmux·tmuxinator·fzf·zoxide·btop·bat·eza·git-delta·yq·tlrc 등 설치 | 설치 기록. bat `0.27.0`·eza `0.23.5`·delta `0.23.0`·yq `4.54.3`·tlrc `1.13.1`은 2026-12-06 설치 |
| herdr | Spark Brewfile의 `brew "herdr"` | 2026-12-28 선언 추가. Spark 장비 설치는 미확인 |
| GNU Stow | `brew install stow` | `2.4.1` 설치(2026-12-06). `setup.sh platform spark`에 필요 |
| Neovim | `brew install bob`, bob으로 설치·선택 | Neovim `0.12.0` 실행 확인 기록 |
| Nerd Font | `scripts/install.sh --fonts` (`modules/fonts.sh`) | JetBrainsMono Nerd Font, 2026-12-06 이후 설치(릴리스 `latest`, 체크섬 확인). macOS Ghostty 설정과 같은 글꼴 |
| 프롬프트·Bash 편집 | Starship은 brew, ble.sh는 외부 저장소를 clone·make하여 `~/.local`에 설치 | 셸 초기화 순서·문제 해결 기록 |
| Ghostty·kitty | `scripts/install.sh --terminals` (`modules/terminals.sh`): Ghostty는 mkasberg/ghostty-ubuntu 릴리스 deb(`GHOSTTY_TAG`, 기본 `1.3.1-0-ppa2`), kitty는 공식 릴리스 txz(`KITTY_VERSION`, 기본 latest)를 `~/.local/kitty.app`에 설치 | 설치 기록. kitty `0.51.1` 설치(2026-12-21), apt의 kitty `0.32.2`(kitty·kitty-doc·kitty-shell-integration)는 제거했고 `kitty-terminfo`만 남겼다. 이미 설치되어 있으면 건너뜀. 렌더링 문제와 미완료 설정도 기록 |
| Python 기본 | 시스템 Python·pip 사용 | Python `3.12.3`; pyenv `3.11.11` 구성과 별개 |
| Docker·NVIDIA 런타임 | 기존 설치를 사용하고 docker 그룹·런타임·GPU 컨테이너 확인 | Docker `29.2.1` 등 관측. 설치 명령은 history에 없어 설치 경로는 확인 필요 |
| Isaac ROS | NVIDIA apt 저장소 등록·`isaac-ros-cli` 설치·Docker 초기화 | `release-4.4`·Ubuntu noble 기준 기록 |
| Isaac Sim·웹 뷰어 | NGC 컨테이너 이미지와 별도 웹 뷰어 이미지 사용 | 최종 사용 이미지 `isaac-sim:6.0.1`, 스트리밍 성공·시행착오 기록 |
| RustDesk | 공식 aarch64 `.deb`를 apt로 설치 | `1.3.8` 기준 절차. brew 시도 후 교체 |
| 3DGS 개발 환경 | brew로 uv 준비, 프로젝트에서 Python `3.12`·PyTorch·gsplat 관리, apt로 Python 헤더 준비 | `~/workspaces/3dgs-lab`; CUDA 13.0용 PyTorch·렌더링 스모크 테스트 기록 |
| VS Code Remote | Mac의 Remote-SSH로 접속하고 원격 확장 사용 | Python·C/C++·AI·편집 확장 목록 보존 |
| AI CLI | Claude Code는 brew 설치, Copilot은 실행 시도 기록 | Copilot 설치 방법은 확인 필요 |
| 원격·브라우저 기타 | Tailscale 사용 기록, Firefox·Chromium 등 실행 시도 | 브라우저 최종 설치·동작은 항목별 확인 필요 |
| 폐기한 원격 환경 | TigerVNC·XFCE를 시도한 뒤 제거 | 현재 구성에서 제외한 과정은 상세 기록에 보존 |

이 버전들은 기존 장비 기록의 관측값입니다. 최신 설치 지침이나 이번 문서 개정에서
재검증한 결과로 사용하지 않습니다. 특히 Docker·GPU 런타임의 설치 출처가 불분명한 부분과
미완료 구성은 [상세 기록](references/spark-setup.md)에 남아 있습니다.

### Bootstrap

`scripts/install.sh`는 `/etc/dgx-release`로 Spark를 판별해 다른 Ubuntu와 다르게 동작합니다.
원격 접속 위주 장비이므로 셸은 bash로 고정하고(`--shell zsh`는 거부), pyenv는 플래그로만 설치합니다.

| 단계 | Spark 동작 | 다른 Ubuntu와의 차이 |
| :--- | :--- | :--- |
| `brew.sh` | [Spark Brewfile](../../platform-configs/packages/Brewfile.spark) 동기화. VS Code 설치 건너뜀 | 공용 `Brewfile.common` 대신 사용. brew `docker`·`tailscale`은 DGX OS 시스템 패키지와 겹치므로 제외 |
| `core.sh` | apt로 git·curl·build-essential, 로그인 셸이 bash인지 확인, ble.sh 빌드·설치(없을 때), bob Neovim `0.12.0`(활성 표시 `Used`·`(active)` 모두 인식), TPM clone(없을 때) | zsh·`chsh zsh`·Oh My Zsh·zsh 플러그인 없음. tmux·stow는 Brewfile로 설치 |
| `dotfiles.sh` | `--profile spark`: `setup.sh profile spark` (기본은 `setup.sh platform spark`) | 기존 파일과 충돌하면 중단 |
| `post_setup.sh` | dotfiles 다음에 실행. tmux 플러그인 설치(`TPM install_plugins`), `bat cache --build`, Claude Code 상태줄 링크(`~/.claude/statusline-command.sh`)와 `settings.json`에 없는 `theme`·`statusLine`·`permissions.defaultMode`만 추가 | 기존 값은 덮어쓰지 않음. macOS는 agents 패키지가 담당하므로 Claude 단계 제외. 전체 병합은 `sync-agents` |
| `rust.sh` | 기본 세트에 포함. rustup·`stable` 툴체인을 `~/.rustup`·`~/.cargo`에 설치 | 같음. `~/.cargo/bin`은 Spark `.bashrc`가 PATH에 추가 |
| `python.sh` | 기본 세트에서 제외. `--python`으로만 실행 | Python은 프로젝트별 uv 가상환경 사용 |
| `terminals.sh` | 기본 세트에서 제외. `--terminals`로만 실행. Ghostty deb와 kitty txz를 GitHub 릴리스에서 받아 API가 알려 주는 SHA-256을 확인한 뒤 설치(Ghostty는 `dpkg -i`, kitty는 `~/.local/kitty.app`과 `~/.local/bin` 링크·데스크톱 항목) | 같은 버전이 이미 있으면 건너뜀. 외부 스크립트는 실행하지 않음. macOS는 Brewfile cask |
| `fonts.sh` | 기본 세트에서 제외. `--fonts`로만 실행. JetBrainsMono Nerd Font를 `~/.local/share/fonts/`에 설치하고 `fc-cache` 실행 | 릴리스 압축 파일의 SHA-256을 확인한 뒤 풀고, 이미 설치되어 있으면 건너뜀. macOS는 Brewfile cask 사용 |

```bash
bash scripts/install.sh --profile spark --dry-run  # 4계층 프로필 세트: brew·core(bash)·dotfiles·post_setup·rust
bash scripts/install.sh --profile spark            # 확인 후 실행
bash scripts/install.sh --python --dry-run         # pyenv 추가 설치 계획 확인
```

최상위 `--dry-run`은 실행할 모듈만 출력합니다. 모듈 내부 명령은 `DRY_RUN=1 bash scripts/modules/core.sh`처럼
모듈을 직접 실행해 확인합니다. Docker·NVIDIA 런타임·Isaac ROS·Isaac Sim·RustDesk는 bootstrap에 포함하지 않으며,
[상세 기록](references/spark-setup.md)의 수동 절차를 따릅니다.

[플랫폼 목록](README.md) · [수동 설정·검증 상세 기록](references/spark-setup.md)
