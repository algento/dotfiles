#!/bin/bash
# Ubuntu 24.04 Desktop의 개발 도구, kitty, Forge를 설치합니다.
exec bash "$(dirname "${BASH_SOURCE[0]}")/../install.sh" \
    --ubuntu-desktop "$@" --ubuntu-version 24.04
