#!/bin/bash
# ==============================================================================
# terminals.sh - GUI 터미널(kitty, Ghostty) 설치 모듈 (Ubuntu/Spark 전용, 선택)
#   kitty는 공식 릴리스를 직접 설치합니다. kitty-brew는 Homebrew에서 설치·갱신합니다.
#   인자 없이 실행하면 Ghostty와 Kitty를 설치합니다.
#   macOS는 Brewfile cask(ghostty)로 설치하므로 건너뜁니다.
#   두 터미널 모두 GitHub 릴리스 파일을 직접 받고, GitHub API가 알려 주는
#   SHA-256(asset digest)을 확인한 뒤 설치합니다. 내려받은 파일은 임시 폴더에서만 다룹니다.
#
#   GHOSTTY_TAG    mkasberg/ghostty-ubuntu 릴리스 태그 (기본 1.3.1-0-ppa2, 24.04용 deb가 있는 최신)
#   KITTY_VERSION  kitty 버전 (기본 latest. 예: 0.51.1)
# ==============================================================================
set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
source "$SCRIPT_DIR/lib/paths.sh"
[ -f "$SCRIPT_DIR/lib/utils.sh" ] && source "$SCRIPT_DIR/lib/utils.sh"

GHOSTTY_TAG="${GHOSTTY_TAG:-1.3.1-0-ppa2}"
KITTY_VERSION="${KITTY_VERSION:-latest}"
case "${1:-}" in
    ""|kitty|kitty-brew) ;;
    *) error_exit "사용법: bash scripts/modules/terminals.sh [kitty|kitty-brew]" ;;
esac

log_info "modules/terminals.sh 실행 중..."

if [ "$OS_TYPE" != "Ubuntu" ]; then
    log_info "Ubuntu가 아니므로 건너뜁니다. (macOS는 Brewfile cask 사용)"
    exit 0
fi

KITTY_APP="$HOME/.local/kitty.app"

sync_kitty_desktop_entries() {
    local app_dir="$1" executable="$2" entry
    local applications="$HOME/.local/share/applications"
    local icons="$HOME/.local/share/icons/hicolor/256x256/apps"
    mkdir -p "$applications" "$icons"
    install -m 0644 "$app_dir/share/icons/hicolor/256x256/apps/kitty.png" "$icons/kitty.png"
    for entry in kitty kitty-open; do
        sed -e "s|^Exec=kitty|Exec=\"$executable\"|" \
            -e "s|^TryExec=kitty$|TryExec=$executable|" \
            "$app_dir/share/applications/$entry.desktop" >"$applications/$entry.desktop"
    done
}

install_brew_kitty() {
    local brew_bin prefix executable resolved app_dir command link
    brew_bin="$(command -v brew || true)"
    brew_bin="${brew_bin:-/home/linuxbrew/.linuxbrew/bin/brew}"
    [ -x "$brew_bin" ] || error_exit "Homebrew를 설치한 뒤 kitty-brew를 실행하세요."

    "$brew_bin" update
    if "$brew_bin" list --cask kitty >/dev/null 2>&1; then
        "$brew_bin" upgrade --cask kitty
    else
        "$brew_bin" install --cask kitty
    fi

    prefix="$("$brew_bin" --prefix)"
    executable="$prefix/bin/kitty"
    [ -x "$executable" ] || error_exit "Homebrew Kitty 실행 파일을 찾지 못했습니다: $executable"
    resolved="$(readlink -f "$executable")"
    app_dir="$(dirname "$(dirname "$resolved")")"
    sync_kitty_desktop_entries "$app_dir" "$executable"

    # 이전 dotfiles 설치가 만든 링크만 Homebrew 실행 파일로 옮깁니다.
    for command in kitty kitten; do
        link="$HOME/.local/bin/$command"
        if [ -L "$link" ] && [ "$(readlink "$link")" = "$KITTY_APP/bin/$command" ]; then
            ln -sfn "$prefix/bin/$command" "$link"
        fi
    done
}

if [ "${1:-}" = "kitty-brew" ]; then
    run_cmd install_brew_kitty
    exit 0
fi

if [ "${DRY_RUN:-0}" != "1" ]; then
    for cmd in curl python3 sha256sum tar xz; do
        has_command "$cmd" || error_exit "${cmd} 명령이 필요합니다."
    done
fi

# GitHub 릴리스 API에서 JSON을 받아 stdout으로 냅니다.
gh_release_json() { # repo tag(latest 허용)
    local path="tags/$2"
    [ "$2" = "latest" ] && path="latest"
    curl -fsSL "https://api.github.com/repos/$1/releases/$path"
}

# 릴리스 JSON(stdin)에서 자산의 다운로드 URL과 SHA-256을 "url sha" 한 줄로 냅니다.
asset_info() { # asset name
    python3 -c '
import json, sys
name = sys.argv[1]
for a in json.load(sys.stdin)["assets"]:
    if a["name"] == name:
        print(a["browser_download_url"], (a.get("digest") or "").removeprefix("sha256:"))
        sys.exit(0)
sys.exit(1)' "$1"
}

# 자산을 받아 체크섬을 확인하고 경로를 stdout으로 냅니다. $1=repo $2=tag $3=asset $4=저장 폴더
fetch_verified() {
    local info url sha
    info="$(gh_release_json "$1" "$2" | asset_info "$3")" || error_exit "릴리스에서 $3 을(를) 찾지 못했습니다."
    read -r url sha <<<"$info"
    [ -n "$sha" ] || error_exit "$3 의 체크섬 정보가 없습니다."
    curl -fsSL -o "$4/$3" "$url"
    [ "$(sha256sum "$4/$3" | awk '{print $1}')" = "$sha" ] || error_exit "$3 체크섬이 일치하지 않습니다."
    echo "$4/$3"
}

# ---------------------------------------------------------------- Ghostty ----
install_ghostty() {
    local tmp deb ver arch
    tmp="$(mktemp -d)"
    trap 'rm -rf "$tmp"' RETURN
    . /etc/os-release
    arch="$(dpkg --print-architecture)"
    ver="${GHOSTTY_TAG%-ppa*}.ppa${GHOSTTY_TAG##*-ppa}"
    deb="$(fetch_verified mkasberg/ghostty-ubuntu "$GHOSTTY_TAG" "ghostty_${ver}_${arch}_${VERSION_ID}.deb" "$tmp")"
    sudo dpkg -i "$deb"
}

if [ -z "${1:-}" ]; then
    # 설치된 deb 버전은 "1.3.1-0~ppa2" 형태입니다.
    want_ghostty="${GHOSTTY_TAG/-ppa/~ppa}"
    if [ "$(dpkg-query -W -f='${Version}' ghostty 2>/dev/null)" = "$want_ghostty" ]; then
        log_info "Ghostty ${want_ghostty}이 이미 설치되어 있습니다. (건너뜀)"
    else
        log_info "Ghostty ${GHOSTTY_TAG} deb를 설치합니다."
        run_cmd install_ghostty
    fi
fi

# ------------------------------------------------------------------ kitty ----
install_kitty() (
    local tmp ver arch tarball binary
    for binary in kitty kitten; do
        if [ -e "$HOME/.local/bin/$binary" ] && [ ! -L "$HOME/.local/bin/$binary" ]; then
            error_exit "기존 $HOME/.local/bin/$binary 파일과 충돌합니다."
        fi
    done
    case "$(uname -m)" in aarch64) arch=arm64 ;; x86_64) arch=x86_64 ;; *) error_exit "지원하지 않는 아키텍처: $(uname -m)" ;; esac
    ver="$KITTY_VERSION"
    if [ "$ver" = "latest" ]; then
        ver="$(gh_release_json kovidgoyal/kitty latest | python3 -c 'import json,sys; print(json.load(sys.stdin)["tag_name"].lstrip("v"))')"
    fi
    if [ -x "$KITTY_APP/bin/kitty" ] && "$KITTY_APP/bin/kitty" --version | grep -q " ${ver} "; then
        log_info "kitty ${ver}이 이미 설치되어 있습니다. 실행 경로를 확인합니다."
    else
        mkdir -p "$HOME/.local"
        tmp="$(mktemp -d "$HOME/.local/.kitty-install.XXXXXX")"
        trap 'rm -rf "$tmp"' EXIT
        tarball="$(fetch_verified kovidgoyal/kitty "v${ver}" "kitty-${ver}-${arch}.txz" "$tmp")"
        mkdir "$tmp/app"
        tar -xJf "$tarball" -C "$tmp/app"
        [ -x "$tmp/app/bin/kitty" ] && [ -x "$tmp/app/bin/kitten" ] ||
            error_exit "Kitty 배포본에서 실행 파일을 찾을 수 없습니다."
        if [ -e "$KITTY_APP" ] || [ -L "$KITTY_APP" ]; then
            mv "$KITTY_APP" "$tmp/previous"
        fi
        if ! mv "$tmp/app" "$KITTY_APP"; then
            if [ -e "$tmp/previous" ] || [ -L "$tmp/previous" ]; then
                mv "$tmp/previous" "$KITTY_APP" || {
                    trap - EXIT
                    error_exit "기존 Kitty를 $tmp/previous에 보관했습니다. 복구가 필요합니다."
                }
            fi
            error_exit "Kitty 설치 폴더를 바꿀 수 없습니다."
        fi
    fi
    mkdir -p "$HOME/.local/bin" "$HOME/.local/share/applications"
    ln -sfn "$KITTY_APP/bin/kitty" "$HOME/.local/bin/kitty"
    ln -sfn "$KITTY_APP/bin/kitten" "$HOME/.local/bin/kitten"
    sync_kitty_desktop_entries "$KITTY_APP" "$KITTY_APP/bin/kitty"
    log_info "kitty ${ver}을 ${KITTY_APP}에 설치했습니다. (~/.local/bin이 PATH에서 /usr/bin보다 앞서야 합니다)"
)

if [ "${1:-}" = kitty ] || [ "${UBUNTU_DESKTOP:-0}" != 1 ] || [ "$UBUNTU_VERSION" != 24.04 ]; then
    log_info "kitty ${KITTY_VERSION}을 ${KITTY_APP}에 설치합니다."
    run_cmd install_kitty
fi

log_success "terminals.sh 모듈 완료!"
