#!/bin/bash
# Keep bootstrap's existing entry point; configuration deployment lives in setup.sh.
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"
source "$SCRIPT_DIR/lib/utils.sh"
source "$SCRIPT_DIR/lib/paths.sh"
platform="$(platform_for_os "$OS_TYPE")"
args=(platform "$platform" --target "$HOME")
[[ "${DRY_RUN:-0}" != 1 ]] || args+=(--dry-run)

backup=""
if [[ "${UBUNTU_DESKTOP:-0}" == 1 && -f "$HOME/.bashrc" && ! -L "$HOME/.bashrc" ]] &&
    cmp -s /etc/skel/.bashrc "$HOME/.bashrc"; then
    # Ubuntu의 새 계정에 생성된 기본 파일만 비교·백업한 후 Stow로 전환합니다.
    if [[ "${DRY_RUN:-0}" == 1 ]]; then
        log_info "Ubuntu 기본 ~/.bashrc를 백업한 뒤 Stow로 연결합니다."
        exit 0
    fi
    backup="$(mktemp -d "$HOME/.dotfiles-backup.desktop.XXXXXX")"
    mv "$HOME/.bashrc" "$backup/.bashrc"
    log_info "Ubuntu 기본 ~/.bashrc 백업: $backup/.bashrc"
fi

if ! bash "$SCRIPT_DIR/setup.sh" "${args[@]}"; then
    if [[ -n "$backup" && ! -e "$HOME/.bashrc" && ! -L "$HOME/.bashrc" ]]; then
        mv "$backup/.bashrc" "$HOME/.bashrc"
        rmdir "$backup"
    fi
    exit 1
fi
