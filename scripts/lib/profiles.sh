#!/bin/bash
# Profile layer definitions following the order: os -> common -> profile -> desktop.

profile_exists() {
    case "${1:-}" in
        macos|linux-desktop|wsl|spark) return 0 ;;
        *) return 1 ;;
    esac
}

profile_layers() {
    case "${1:-}" in
        macos)
            printf '%s\n' os/macos common profiles/macos desktop
            ;;
        linux-desktop)
            printf '%s\n' os/linux common profiles/linux-desktop desktop
            ;;
        wsl)
            printf '%s\n' os/linux common profiles/wsl
            ;;
        spark)
            printf '%s\n' os/linux common profiles/spark
            ;;
        *)
            printf '지원되지 않는 프로필입니다: %s\n' "${1:-}" >&2
            return 1
            ;;
    esac
}
