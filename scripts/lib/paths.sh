#!/bin/bash
# Locate configuration sources relative to this checkout, never the caller's cwd.
DOTFILES_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd -P)"
PLATFORM_CONFIGS_DIR="$DOTFILES_ROOT/platform-configs"
APP_CONFIGS_DIR="$DOTFILES_ROOT/app-configs"

platform_for_os() {
    case "$1" in
        macOS) printf '%s\n' macos ;;
        Ubuntu)
            # DGX Spark는 Ubuntu 기반이지만 전용 설정을 사용합니다.
            if grep -qs '^DGX_NAME="DGX Spark"' "${DGX_RELEASE_FILE:-/etc/dgx-release}"; then
                printf '%s\n' spark
            else
                printf '%s\n' ubuntu-arm-2404
            fi ;;
        *) printf '지원되지 않는 OS입니다: %s\n' "$1" >&2; return 1 ;;
    esac
}
