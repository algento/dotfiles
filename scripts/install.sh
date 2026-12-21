#!/bin/bash
# ==============================================================================
# install.sh - Dev-Env-Management Bootstrap Entry Point
# ==============================================================================

set -e
set -E

# Resolve script directory path
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Source utility functions
source "$SCRIPT_DIR/lib/paths.sh"
if [ -f "$SCRIPT_DIR/lib/utils.sh" ]; then
    source "$SCRIPT_DIR/lib/utils.sh"
else
    echo "[ERROR] scripts/lib/utils.sh 를 찾을 수 없습니다." >&2
    exit 1
fi

# Set up error trapping (Omakub pattern)
trap 'trap_error ${LINENO} $? "$BASH_COMMAND"' ERR

# Display Help Message
show_help() {
    cat <<EOF
사용법: bash scripts/install.sh [옵션...]

옵션:
  -h, --help      도움말 메시지를 출력하고 종료합니다.
  -d, --dry-run   실제 설치 명령을 실행하지 않고 예상 수행 동작만 출력합니다.
  --core          기본 셸(--shell), git, tmux, nvim 공통 도구를 설치합니다.
  --shell NAME    Ubuntu 기본 셸을 bash 또는 zsh로 지정합니다 (--core와 함께 사용).
                  DGX Spark는 bash로 고정이며, macOS는 zsh로 고정입니다.
                  생략하면 터미널에서는 물어보고, 비대화형 실행에서는 zsh를 사용합니다.
  --macos         Homebrew, AeroSpace, Ghostty, Yazi 등 macOS용 도구를 설치합니다.
  --ubuntu        apt 패키지 및 Ubuntu 전용 설정을 설치합니다.
  --python        pyenv 및 uv를 사용하여 파이썬 개발 환경을 구축합니다.
  --rust          rustup 및 stable 툴체인을 설치합니다.
  --terminals     kitty(apt)와 Ghostty(외부 설치 스크립트)를 설치합니다. Ubuntu/Spark 전용.
  --fonts         Nerd Font(JetBrainsMono)를 설치합니다. macOS는 Brewfile cask를 사용하므로 건너뜁니다.

설정 파일만 적용하려면 bash scripts/setup.sh --help 를 확인하세요.

※ 옵션을 명시하지 않고 실행할 경우, 대화형 셸 환경에서는 확인 과정을 거친 후
   OS 감지 결과에 맞춰 기본 모듈 세트가 자동 가동됩니다.
EOF
}

# Default Options Status
export DRY_RUN=0
INSTALL_CORE=0
INSTALL_MACOS=0
INSTALL_UBUNTU=0
INSTALL_PYTHON=0
INSTALL_RUST=0
INSTALL_FONTS=0
INSTALL_TERMINALS=0
HAS_FLAG=0
REQUESTED_SHELL=""

# Parse Command Line Arguments
while [[ $# -gt 0 ]]; do
    case "$1" in
        -h|--help)
            show_help
            exit 0
            ;;
        -d|--dry-run)
            export DRY_RUN=1
            shift
            ;;
        --core)
            INSTALL_CORE=1
            HAS_FLAG=1
            shift
            ;;
        --macos)
            INSTALL_MACOS=1
            HAS_FLAG=1
            shift
            ;;
        --ubuntu)
            INSTALL_UBUNTU=1
            HAS_FLAG=1
            shift
            ;;
        --python)
            INSTALL_PYTHON=1
            HAS_FLAG=1
            shift
            ;;
        --rust)
            INSTALL_RUST=1
            HAS_FLAG=1
            shift
            ;;
        --terminals)
            INSTALL_TERMINALS=1
            HAS_FLAG=1
            shift
            ;;
        --fonts)
            INSTALL_FONTS=1
            HAS_FLAG=1
            shift
            ;;
        --shell)
            [[ $# -ge 2 ]] || error_exit "--shell 값이 필요합니다 (bash 또는 zsh)."
            case "$2" in bash|zsh) REQUESTED_SHELL="$2" ;; *) error_exit "지원하지 않는 셸입니다: $2 (bash 또는 zsh)" ;; esac
            shift 2
            ;;
        *)
            error_exit "알 수 없는 옵션입니다: $1 (도움말을 보려면 --help 를 사용하세요)"
            ;;
    esac
done

# Perform Pre-flight Check (OS & Shell Check)
pre_flight_check

# 플랫폼(설정 모음) 결정: macOS → macos, Ubuntu → spark 또는 ubuntu-arm-2404
PLATFORM="$(platform_for_os "$OS_TYPE")"
export PLATFORM
log_info "플랫폼: ${PLATFORM}"

# Handle Default Installation Selection (No flags provided)
if [ "$HAS_FLAG" = "0" ]; then
    # Check if standard input is a terminal (Interactive environment)
    if [ -t 0 ]; then
        echo -e -n "${YELLOW}[PROMPT] 지정된 설치 모듈 플래그가 없습니다. 현재 OS(${OS_TYPE})에 맞춰 기본 모듈 세트를 설치할까요? [y/N]: ${NC}"
        read -r answer
        case "$answer" in
            [yY][eE][sS]|[yY])
                log_info "기본 설치 구성을 승인하셨습니다."
                ;;
            *)
                log_info "설치가 취소되었습니다."
                exit 0
                ;;
        esac
    fi

    # Activate default modules
    INSTALL_CORE=1
    if [ "$OS_TYPE" = "macOS" ]; then
        INSTALL_MACOS=1
    elif [ "$OS_TYPE" = "Ubuntu" ]; then
        INSTALL_UBUNTU=1
    fi
    INSTALL_RUST=1
    # Spark는 프로젝트별 uv로 Python을 관리하므로 pyenv는 --python으로만 설치합니다.
    if [ "$PLATFORM" != "spark" ]; then
        INSTALL_PYTHON=1
    fi
fi

# 기본 셸 결정 (core 모듈이 사용)
if [ "$OS_TYPE" = "macOS" ]; then
    [ "$REQUESTED_SHELL" != "bash" ] || error_exit "macOS는 zsh 구성만 지원합니다."
    TARGET_SHELL=zsh
elif [ "$PLATFORM" = "spark" ]; then
    [ "$REQUESTED_SHELL" != "zsh" ] || error_exit "DGX Spark는 bash 구성만 지원합니다."
    TARGET_SHELL=bash
elif [ -n "$REQUESTED_SHELL" ]; then
    TARGET_SHELL="$REQUESTED_SHELL"
elif [ "$INSTALL_CORE" = "1" ] && [ -t 0 ]; then
    echo -e -n "${YELLOW}[PROMPT] 기본 셸을 선택하세요 [zsh/bash] (기본 zsh): ${NC}"
    read -r answer
    case "$answer" in bash) TARGET_SHELL=bash ;; ""|zsh) TARGET_SHELL=zsh ;; *) error_exit "지원하지 않는 셸입니다: $answer" ;; esac
else
    TARGET_SHELL=zsh
fi
export TARGET_SHELL
log_info "기본 셸: ${TARGET_SHELL}"

# ==============================================================================
# Execute Modular Installation Scripts
# ==============================================================================
log_info "설치를 시작합니다..."

# 1. OS-specific / Common Package Manager Setup
if { [ "$INSTALL_MACOS" = "1" ] && [ "$OS_TYPE" = "macOS" ]; } || { [ "$INSTALL_UBUNTU" = "1" ] && [ "$OS_TYPE" = "Ubuntu" ]; }; then
    run_cmd bash "$SCRIPT_DIR/modules/brew.sh"
fi

# 2. Core Development Environment (shell, bob-nvim)
if [ "$INSTALL_CORE" = "1" ]; then
    run_cmd bash "$SCRIPT_DIR/modules/core.sh"
fi

# 3. Dotfiles Symlink Deployment (Stow)
if [ "$INSTALL_MACOS" = "1" ] && [ "$OS_TYPE" = "macOS" ]; then
    run_cmd bash "$SCRIPT_DIR/modules/dotfiles.sh"
fi

if [ "$INSTALL_UBUNTU" = "1" ] && [ "$OS_TYPE" = "Ubuntu" ]; then
    run_cmd bash "$SCRIPT_DIR/modules/dotfiles.sh"
fi

# 3.05 dotfiles 연결 뒤 후속 단계 (tmux 플러그인, bat 캐시, Claude 상태줄)
if { [ "$INSTALL_UBUNTU" = "1" ] && [ "$OS_TYPE" = "Ubuntu" ]; } || { [ "$INSTALL_MACOS" = "1" ] && [ "$OS_TYPE" = "macOS" ]; }; then
    run_cmd bash "$SCRIPT_DIR/modules/post_setup.sh"
fi

# 3.1 macOS System Preferences Setup (Configuration as Code)
if [ "$INSTALL_MACOS" = "1" ] && [ "$OS_TYPE" = "macOS" ]; then
    run_cmd bash "$SCRIPT_DIR/modules/macos_defaults.sh"
fi

# 4. Runtime Environment Setup
if [ "$INSTALL_PYTHON" = "1" ]; then
    run_cmd bash "$SCRIPT_DIR/modules/python.sh"
fi

if [ "$INSTALL_RUST" = "1" ]; then
    run_cmd bash "$SCRIPT_DIR/modules/rust.sh"
fi

# 4.1 GUI 터미널 (opt-in)
if [ "$INSTALL_TERMINALS" = "1" ]; then
    run_cmd bash "$SCRIPT_DIR/modules/terminals.sh"
fi

# 5. Fonts (opt-in: GUI 터미널을 직접 쓰는 장비에서만 필요)
if [ "$INSTALL_FONTS" = "1" ]; then
    run_cmd bash "$SCRIPT_DIR/modules/fonts.sh"
fi

log_success "모든 설치 태스크가 정상 완료되었습니다!"
echo -e "${YELLOW}Note: 변경을 반영하려면 터미널을 다시 시작하거나 'source ~/.${TARGET_SHELL}rc'를 실행하세요.${NC}"
