#!/bin/bash
# Keep bootstrap's existing entry point; configuration deployment lives in setup.sh.
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"
source "$SCRIPT_DIR/lib/utils.sh"
source "$SCRIPT_DIR/lib/paths.sh"

if [[ "${USE_PROFILE_LAYOUT:-0}" == 1 && -n "${DOT_PROFILE:-}" ]]; then
    profile_args=(profile "$DOT_PROFILE" --target "$HOME")
    [[ "${DRY_RUN:-0}" != 1 ]] || profile_args+=(--dry-run)
    exec bash "$SCRIPT_DIR/setup.sh" "${profile_args[@]}"
fi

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

# WSL은 화면용 패키지(ghostty·kitty·mpv)를 빼고 WSL 전용 설정을 더합니다.
wsl=0
if [[ "$platform" == ubuntu-arm-2404 && "${IS_WSL:-0}" == 1 ]]; then
    wsl=1
    for package in home lazydocker lazygit nvim yazi; do
        args+=(--package "$package")
    done
fi

if ! bash "$SCRIPT_DIR/setup.sh" "${args[@]}"; then
    if [[ -n "$backup" && ! -e "$HOME/.bashrc" && ! -L "$HOME/.bashrc" ]]; then
        mv "$backup/.bashrc" "$HOME/.bashrc"
        rmdir "$backup"
    fi
    exit 1
fi

if [[ "$wsl" == 1 ]]; then
    wsl_args=(platform wsl --target "$HOME")
    [[ "${DRY_RUN:-0}" != 1 ]] || wsl_args+=(--dry-run)
    bash "$SCRIPT_DIR/setup.sh" "${wsl_args[@]}"
fi
