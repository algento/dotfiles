#!/bin/bash
# Keep bootstrap's existing entry point; configuration deployment lives in setup.sh.
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"
source "$SCRIPT_DIR/lib/utils.sh"
source "$SCRIPT_DIR/lib/paths.sh"
platform="$(platform_for_os "$OS_TYPE")"
args=(platform "$platform" --target "$HOME")
[[ "${DRY_RUN:-0}" != 1 ]] || args+=(--dry-run)
bash "$SCRIPT_DIR/setup.sh" "${args[@]}"
