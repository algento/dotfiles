#!/bin/bash
# ==============================================================================
# terminals.sh - GUI 터미널(kitty, Ghostty) 설치 모듈 (Ubuntu/Spark 전용, 선택)
#   macOS는 Brewfile cask(ghostty)로 설치하므로 건너뜁니다.
#   Ghostty는 mkasberg/ghostty-ubuntu 설치 스크립트를 내려받아 실행합니다.
#   내용을 확인하려면 DRY_RUN=1 로 먼저 확인하세요.
# ==============================================================================
set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
source "$SCRIPT_DIR/lib/paths.sh"
[ -f "$SCRIPT_DIR/lib/utils.sh" ] && source "$SCRIPT_DIR/lib/utils.sh"

GHOSTTY_INSTALLER_URL="https://raw.githubusercontent.com/mkasberg/ghostty-ubuntu/HEAD/install.sh"

log_info "modules/terminals.sh 실행 중..."

if [ "$OS_TYPE" != "Ubuntu" ]; then
    log_info "Ubuntu가 아니므로 건너뜁니다. (macOS는 Brewfile cask 사용)"
    exit 0
fi

if dpkg -s kitty &>/dev/null; then
    log_info "kitty가 이미 설치되어 있습니다. (건너뜀)"
else
    run_cmd sudo apt install -y kitty
fi

install_ghostty() {
    local tmp
    tmp="$(mktemp -d)"
    trap 'rm -rf "$tmp"' RETURN
    curl -fsSL -o "$tmp/ghostty-install.sh" "$GHOSTTY_INSTALLER_URL"
    bash "$tmp/ghostty-install.sh"
}

if dpkg -s ghostty &>/dev/null; then
    log_info "Ghostty가 이미 설치되어 있습니다. (건너뜀)"
else
    run_cmd install_ghostty
fi

log_success "terminals.sh 모듈 완료!"
