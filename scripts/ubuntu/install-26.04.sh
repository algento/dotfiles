#!/bin/bash
# Ubuntu 26.04 Desktop의 개발 도구, Ghostty, O-Tiling을 설치합니다.
exec bash "$(dirname "${BASH_SOURCE[0]}")/../install.sh" \
    --ubuntu-desktop "$@" --ubuntu-version 26.04
