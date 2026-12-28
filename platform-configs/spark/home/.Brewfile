# DGX Spark (aarch64 Linuxbrew) - 원격 CLI 위주 구성
# Docker·NVIDIA 런타임·Tailscale은 DGX OS 시스템 패키지를 사용하므로 넣지 않습니다.
# 적용: brew bundle --file=~/.Brewfile  (scripts/install.sh --ubuntu가 자동 실행)

# ── 셸·프롬프트 (bash + ble.sh) ──
brew "starship"
brew "zoxide"
brew "fzf"

# ── 설정 적용 ──
brew "stow"

# ── 편집기 ──
# Neovim 버전 관리. 버전 핀은 scripts/modules/core.sh에서 지정
brew "bob"

# ── 터미널 도구 ──
brew "tmux"
brew "tmuxinator"
brew "herdr"       # 터미널용 에이전트 멀티플렉서
brew "yazi"
brew "fd"         # yazi 파일 검색
brew "ripgrep"    # yazi 내용 검색
brew "p7zip"      # yazi 압축 해제·압축(7z)
brew "lazygit"
brew "lazydocker"
brew "btop"
brew "bat"         # cat 대체, 구문 강조
brew "markdownlint-cli2"  # 마크다운 린터(Neovim lang.markdown, node 의존성 포함)
brew "llvm"  # clangd·clang-tidy 포함(Neovim lang.clangd, Mason에 arm64 clangd 없음)
brew "eza"         # ls 대체
brew "git-delta"   # git diff pager (.gitconfig의 core.pager)
brew "yq"          # YAML 처리
brew "tlrc"        # tldr 클라이언트
brew "gh"

# ── Python (프로젝트별 가상환경) ──
brew "uv"

# ── AI CLI ──
cask "claude-code"

# ── 원격 데스크톱 보조 (RustDesk·X11 자동화) ──
brew "xdotool"
