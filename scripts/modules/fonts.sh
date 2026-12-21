#!/bin/bash
# ==============================================================================
# fonts.sh - Nerd Font 설치 모듈 (Linux: ~/.local/share/fonts, macOS: Brewfile cask)
# ==============================================================================
set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
if [ -f "$SCRIPT_DIR/lib/utils.sh" ]; then
    source "$SCRIPT_DIR/lib/utils.sh"
fi

# macOS Ghostty 설정과 같은 글꼴을 기본값으로 씁니다. 환경변수로 바꿀 수 있습니다.
#   NERD_FONT        nerd-fonts 릴리스 자산 이름 (예: JetBrainsMono, Meslo)
#   NERD_FONT_FAMILY fc-list에 나타나는 글꼴 패밀리 이름 (설치 여부 확인용)
NERD_FONT="${NERD_FONT:-JetBrainsMono}"
NERD_FONT_FAMILY="${NERD_FONT_FAMILY:-JetBrainsMono Nerd Font}"
FONT_DIR="${FONT_DIR:-$HOME/.local/share/fonts/${NERD_FONT}NerdFont}"
RELEASE_URL="https://github.com/ryanoasis/nerd-fonts/releases/latest/download"

log_info "modules/fonts.sh 실행 중..."

if [ "$(uname -s)" = "Darwin" ]; then
    log_info "macOS는 Brewfile의 font cask로 설치합니다. (건너뜀)"
    exit 0
fi

# 릴리스 압축 파일을 받아 체크섬을 확인한 뒤 FONT_DIR에 풀고 글꼴 캐시를 갱신합니다.
# 내려받은 파일은 새로 만든 임시 디렉터리에서만 다룹니다.
install_nerd_font() {
    local tmp
    tmp="$(mktemp -d)"
    trap 'rm -rf "$tmp"' RETURN

    curl -fsSL -o "$tmp/font.tar.xz" "$RELEASE_URL/${NERD_FONT}.tar.xz"
    curl -fsSL -o "$tmp/SHA-256.txt" "$RELEASE_URL/SHA-256.txt"

    local expected actual
    expected="$(awk -v f="${NERD_FONT}.tar.xz" '$2 == f { print $1 }' "$tmp/SHA-256.txt")"
    actual="$(sha256sum "$tmp/font.tar.xz" | awk '{ print $1 }')"
    [ -n "$expected" ] || error_exit "체크섬 목록에서 ${NERD_FONT}.tar.xz를 찾지 못했습니다."
    [ "$expected" = "$actual" ] || error_exit "체크섬이 일치하지 않습니다: 기대 ${expected}, 실제 ${actual}"

    mkdir -p "$FONT_DIR"
    tar -xJf "$tmp/font.tar.xz" -C "$FONT_DIR"
    fc-cache -f "$FONT_DIR"
}

if [ "${DRY_RUN:-0}" != "1" ] && fc-list : family 2>/dev/null | grep -qi "$NERD_FONT_FAMILY"; then
    log_info "${NERD_FONT_FAMILY}이 이미 설치되어 있습니다. (건너뜀)"
else
    if [ "${DRY_RUN:-0}" != "1" ]; then
        for cmd in curl tar xz sha256sum fc-cache; do
            has_command "$cmd" || error_exit "${cmd} 명령이 필요합니다."
        done
    fi
    log_info "${NERD_FONT_FAMILY}을 ${FONT_DIR}에 설치합니다."
    run_cmd install_nerd_font
fi

if [ "${DRY_RUN:-0}" != "1" ]; then
    log_success "설치된 글꼴: $(fc-list : family | grep -i "$NERD_FONT_FAMILY" | sort -u | head -3 | tr '\n' ';')"
fi
log_success "fonts.sh 모듈 설치 완료!"
