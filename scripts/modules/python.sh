#!/bin/bash
# ==============================================================================
# python.sh - Python Runtime Environment Setup Module (uv + pixi)
# ==============================================================================
set -e

# Resolve script directory and source utilities if run directly
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
if [ -f "$SCRIPT_DIR/lib/utils.sh" ]; then
    source "$SCRIPT_DIR/lib/utils.sh"
fi

log_info "modules/python.sh 실행 중..."

TARGET_PYTHON_VERSION="3.11.15"

# ==============================================================================
# 1. Install uv and Python Runtime
# ==============================================================================
export PATH="$HOME/.local/bin:$PATH"

if [ "${DRY_RUN:-0}" = "1" ] || ! has_command uv; then
    log_info "uv 패키지 매니저를 설치합니다..."
    run_cmd env UV_NO_MODIFY_PATH=1 bash -o pipefail -c 'curl -LsSf https://astral.sh/uv/install.sh | sh'
    export PATH="$HOME/.local/bin:$PATH"
else
    log_info "uv 패키지 매니저가 이미 설치되어 있습니다. (건너뜀)"
fi

log_info "uv로 Python v${TARGET_PYTHON_VERSION} 설치 상태를 확인합니다."
run_cmd uv python install "$TARGET_PYTHON_VERSION"

if [ "${DRY_RUN:-0}" != "1" ] && has_command uv; then
    log_success "설치된 uv 버전: $(uv --version)"
fi

# ==============================================================================
# 2. Install pixi
# ==============================================================================
export PATH="$HOME/.pixi/bin:$PATH"

if [ "${DRY_RUN:-0}" = "1" ] || ! has_command pixi; then
    log_info "pixi 패키지 매니저를 설치합니다..."
    if [ "${OS_TYPE:-}" = "macOS" ] && has_command brew; then
        run_cmd brew install pixi
    else
        run_cmd env PIXI_NO_PATH_UPDATE=1 bash -o pipefail -c 'curl -fsSL https://pixi.sh/install.sh | sh'
    fi
else
    log_info "pixi가 이미 설치되어 있습니다. (건너뜀)"
fi

if [ "${DRY_RUN:-0}" != "1" ] && has_command pixi; then
    log_success "설치된 pixi 버전: $(pixi --version)"
fi

log_success "python.sh 모듈 설치 완료!"
