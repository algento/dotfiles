#!/bin/bash
# Detect OS, distro, version, CPU architecture, WSL, desktop, and default profile.
# Supports environment overrides (DOT_UNAME_S, DOT_UNAME_M, OS_RELEASE_FILE,
# DGX_RELEASE_FILE, PROC_VERSION_FILE) for deterministic isolated testing.

dot_detect_os() {
    local uname_s="${DOT_UNAME_S:-$(uname -s)}"
    case "$uname_s" in
        Darwin) printf '%s\n' macos ;;
        Linux)  printf '%s\n' linux ;;
        *)      printf '%s\n' unknown ;;
    esac
}

dot_detect_arch() {
    local uname_m="${DOT_UNAME_M:-$(uname -m)}"
    case "$uname_m" in
        arm64|aarch64)  printf '%s\n' arm64 ;;
        x86_64|amd64)   printf '%s\n' amd64 ;;
        *)              printf '%s\n' "$uname_m" ;;
    esac
}

dot_detect_is_wsl() {
    local os="${1:-$(dot_detect_os)}"
    if [[ "$os" != linux ]]; then
        printf '0\n'
        return 0
    fi
    if [[ -n "${WSL_DISTRO_NAME:-}" || -n "${WSL_INTEROP:-}" ]]; then
        printf '1\n'
        return 0
    fi
    local proc_version="${PROC_VERSION_FILE:-/proc/version}"
    if [[ -r "$proc_version" ]] && grep -qiE '(microsoft|wsl)' "$proc_version"; then
        printf '1\n'
        return 0
    fi
    printf '0\n'
}

dot_detect_distro() {
    local os="${1:-$(dot_detect_os)}"
    if [[ "$os" == macos ]]; then
        printf 'darwin\n'
        return 0
    fi
    local dgx_release="${DGX_RELEASE_FILE:-/etc/dgx-release}"
    if [[ -r "$dgx_release" ]] && grep -qs '^DGX_NAME="DGX Spark"' "$dgx_release"; then
        printf 'dgx\n'
        return 0
    fi
    local os_release="${OS_RELEASE_FILE:-/etc/os-release}"
    if [[ -r "$os_release" ]]; then
        local id
        id=$(awk -F= '$1=="ID" { gsub(/"/, "", $2); print $2; exit }' "$os_release")
        if [[ -n "$id" ]]; then
            printf '%s\n' "$id"
            return 0
        fi
    fi
    printf 'unknown\n'
}

dot_detect_os_version() {
    local os="${1:-$(dot_detect_os)}"
    if [[ -n "${DOT_OS_VERSION_OVERRIDE:-}" ]]; then
        printf '%s\n' "$DOT_OS_VERSION_OVERRIDE"
        return 0
    fi
    if [[ "$os" == macos ]]; then
        if command -v sw_vers >/dev/null 2>&1; then
            sw_vers -productVersion
            return 0
        fi
        printf 'unknown\n'
        return 0
    fi
    local os_release="${OS_RELEASE_FILE:-/etc/os-release}"
    if [[ -r "$os_release" ]]; then
        local ver
        ver=$(awk -F= '$1=="VERSION_ID" { gsub(/"/, "", $2); print $2; exit }' "$os_release")
        if [[ -n "$ver" ]]; then
            printf '%s\n' "$ver"
            return 0
        fi
    fi
    printf 'unknown\n'
}

dot_detect_has_desktop() {
    local os="${1:-$(dot_detect_os)}"
    local is_wsl="${2:-$(dot_detect_is_wsl "$os")}"
    if [[ "$os" == macos ]]; then
        printf '1\n'
        return 0
    fi
    if [[ "$is_wsl" == "1" ]]; then
        printf '0\n'
        return 0
    fi
    if [[ -n "${XDG_CURRENT_DESKTOP:-}" || -n "${WAYLAND_DISPLAY:-}" || -n "${DISPLAY:-}" ]]; then
        printf '1\n'
        return 0
    fi
    printf '0\n'
}

dot_detect_profile() {
    local os="${1:-$(dot_detect_os)}"
    local distro="${2:-$(dot_detect_distro "$os")}"
    local is_wsl="${3:-$(dot_detect_is_wsl "$os")}"
    if [[ "$os" == macos ]]; then
        printf 'macos\n'
        return 0
    fi
    if [[ "$distro" == dgx ]]; then
        printf 'spark\n'
        return 0
    fi
    if [[ "$is_wsl" == "1" ]]; then
        printf 'wsl\n'
        return 0
    fi
    if [[ "$os" == linux ]]; then
        printf 'linux-desktop\n'
        return 0
    fi
    printf 'unknown\n'
}

detect_environment() {
    DOT_OS="$(dot_detect_os)"
    DOT_ARCH="$(dot_detect_arch)"
    DOT_IS_WSL="$(dot_detect_is_wsl "$DOT_OS")"
    DOT_DISTRO="$(dot_detect_distro "$DOT_OS")"
    DOT_OS_VERSION="$(dot_detect_os_version "$DOT_OS")"
    DOT_HAS_DESKTOP="$(dot_detect_has_desktop "$DOT_OS" "$DOT_IS_WSL")"
    DOT_PROFILE="$(dot_detect_profile "$DOT_OS" "$DOT_DISTRO" "$DOT_IS_WSL")"
    export DOT_OS DOT_ARCH DOT_IS_WSL DOT_DISTRO DOT_OS_VERSION DOT_HAS_DESKTOP DOT_PROFILE
}
