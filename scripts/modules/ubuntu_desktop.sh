#!/bin/bash
# Ubuntu Desktop에만 필요한 앱과 시스템 패키지입니다.
set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
source "$SCRIPT_DIR/lib/utils.sh"
source "$SCRIPT_DIR/lib/paths.sh"

case "$UBUNTU_VERSION" in
    24.04) terminal_packages=() ;;
    26.04) terminal_packages=(ghostty) ;;
    *) error_exit "Ubuntu Desktop 패키지는 24.04·26.04에서 지원합니다." ;;
esac

if [ "${1:-}" = "configure-apps" ]; then
    code_settings="${XDG_CONFIG_HOME:-$HOME/.config}/Code/User"
    if [ "${TARGET_SHELL:-zsh}" = "zsh" ] && [ ! -e "$code_settings/settings.json" ] &&
        [ ! -L "$code_settings/settings.json" ]; then
        run_cmd mkdir -p "$code_settings"
        run_cmd bash "$SCRIPT_DIR/setup.sh" app vscode --target "$code_settings" --file settings.json
    fi

    vault="${OBSIDIAN_VAULT:-$HOME/Github/docs/obsidian-sync}"
    if [ -d "$vault/.obsidian" ] && [ ! -L "$vault/.obsidian" ]; then
        snippets=()
        for source_file in "$APP_CONFIGS_DIR"/obsidian/snippets/*.css; do
            file="snippets/${source_file##*/}"
            if [ ! -e "$vault/.obsidian/$file" ] && [ ! -L "$vault/.obsidian/$file" ]; then
                snippets+=(--file "$file")
            fi
        done
        if [ "${#snippets[@]}" -gt 0 ]; then
            run_cmd bash "$SCRIPT_DIR/setup.sh" app obsidian --target "$vault/.obsidian" "${snippets[@]}"
        fi
    else
        log_info "Obsidian 보관소가 아직 없습니다. 보관소를 준비하면 CSS 스니펫을 적용할 수 있습니다."
    fi
    exit 0
fi

run_cmd sudo apt-get update
run_cmd sudo apt-get install -y "${terminal_packages[@]}" ibus-hangul fonts-noto-cjk fonts-firacode \
    fontconfig wl-clipboard python3-gi python3-venv xz-utils

# 기존 설치가 있으면 그 배포 방식을 유지합니다.
if [ "${DRY_RUN:-0}" = "1" ] || {
    ! has_command obsidian && ! dpkg -s obsidian >/dev/null 2>&1 && ! snap list obsidian >/dev/null 2>&1;
}; then
    run_cmd sudo snap install obsidian --classic
fi
