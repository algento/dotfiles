#!/bin/bash
# Ubuntu GNOME 세션에서 해당 릴리스용 타일링 확장을 설치합니다.
set -e

source "$(dirname "${BASH_SOURCE[0]}")/../lib/utils.sh"

case "$UBUNTU_VERSION" in
    24.04) name=Forge; uuid=forge@jmmaranan.com ;;
    26.04) name=O-Tiling; uuid=o-tiling@oliwebd.github.com ;;
    *) error_exit "타일링 확장 설치는 Ubuntu 24.04·26.04의 GNOME 데스크톱에서 지원합니다." ;;
esac

shell_extensions=(
    gdbus call --session --timeout 300
    --dest org.gnome.Shell.Extensions
    --object-path /org/gnome/Shell/Extensions
)

if [ "${DRY_RUN:-0}" = "1" ]; then
    log_info "Ubuntu $UBUNTU_VERSION 타일링 확장: $name"
    run_cmd "${shell_extensions[@]}" --method org.gnome.Shell.Extensions.InstallRemoteExtension "$uuid"
    exit 0
fi

if [ "$EUID" = "0" ] || ! has_command gnome-extensions || ! has_command gdbus; then
    error_exit "Ubuntu GNOME 데스크톱에 로그인한 일반 사용자로 실행하세요."
fi
installed="$(gnome-extensions list)" || error_exit "현재 GNOME 세션에 연결할 수 없습니다."
if grep -Fxq "$uuid" <<< "$installed"; then
    enabled="$(gnome-extensions list --enabled)" || error_exit "활성화된 GNOME 확장을 확인할 수 없습니다."
    if ! grep -Fxq "$uuid" <<< "$enabled"; then
        gnome-extensions enable "$uuid" || error_exit "$name 확장을 활성화할 수 없습니다."
    fi
    log_info "$name 확장이 이미 설치되어 있습니다."
    exit 0
fi

log_info "GNOME에 표시되는 $name 설치 대화상자를 확인하세요."
result="$("${shell_extensions[@]}" --method org.gnome.Shell.Extensions.InstallRemoteExtension "$uuid")" ||
    error_exit "$name 설치에 실패했습니다. GNOME 데스크톱 세션에서 다시 실행하세요."

case "$result" in
    "('successful',)") log_success "$name 설치를 완료했습니다." ;;
    "('cancelled',)") error_exit "$name 설치가 취소되었습니다." ;;
    *) error_exit "$name 설치 결과를 확인할 수 없습니다: $result" ;;
esac
