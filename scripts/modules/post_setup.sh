#!/bin/bash
# ==============================================================================
# post_setup.sh - dotfiles 연결 뒤에 필요한 후속 단계
#   1. tmux 플러그인(TPM) 설치      2. bat 테마 캐시 빌드
#   3. Claude Code 상태줄 연결 (macOS는 agents 패키지가 담당하므로 제외)
# 모두 이미 되어 있으면 건너뜁니다.
# ==============================================================================
set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
source "$SCRIPT_DIR/lib/paths.sh"
[ -f "$SCRIPT_DIR/lib/utils.sh" ] && source "$SCRIPT_DIR/lib/utils.sh"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

if ! command -v brew &>/dev/null && [ -x /home/linuxbrew/.linuxbrew/bin/brew ]; then
    eval "$(/home/linuxbrew/.linuxbrew/bin/brew shellenv)"
fi

log_info "modules/post_setup.sh 실행 중..."

# ------------------------------------------------------------------------------
# 1. tmux 플러그인: 설정 파일의 @plugin 목록 중 아직 없는 것만 설치
# ------------------------------------------------------------------------------
TPM_DIR="$HOME/.tmux/plugins/tpm"
if [ ! -x "$TPM_DIR/bin/install_plugins" ] && [ "${DRY_RUN:-0}" != "1" ]; then
    log_warn "TPM이 없어 tmux 플러그인 설치를 건너뜁니다. (core 모듈이 먼저 필요)"
elif [ ! -f "$HOME/.tmux.conf" ] && [ "${DRY_RUN:-0}" != "1" ]; then
    log_warn "~/.tmux.conf가 없어 tmux 플러그인 설치를 건너뜁니다."
else
    log_info "tmux 플러그인을 설치합니다(이미 설치된 것은 건너뜀)."
    run_cmd env TMUX_PLUGIN_MANAGER_PATH="$HOME/.tmux/plugins/" "$TPM_DIR/bin/install_plugins"
fi

# ------------------------------------------------------------------------------
# 2. bat 테마 캐시: 사용자 테마 파일이 있을 때만
# ------------------------------------------------------------------------------
if has_command bat && [ -d "$HOME/.config/bat/themes" ]; then
    log_info "bat 테마 캐시를 빌드합니다."
    run_cmd bat cache --build
else
    log_info "bat 또는 사용자 테마가 없어 캐시 빌드를 건너뜁니다."
fi

# ------------------------------------------------------------------------------
# 3. Claude Code 상태줄: 공유 스크립트 링크 + settings.json에 없는 키만 추가
#    (기존 값은 덮어쓰지 않습니다. 전체 병합은 scripts/sync-agents 담당)
# ------------------------------------------------------------------------------
if [ "$OS_TYPE" != "macOS" ]; then
    SRC="$REPO_ROOT/platform-configs/common/agents/.claude/statusline-command.sh"
    DEST="$HOME/.claude/statusline-command.sh"
    if [ "${USE_PROFILE_LAYOUT:-0}" = "1" ] && [ -L "$DEST" ]; then
        log_info "Claude 상태줄 링크가 이미 프로필(common/agents)로 연결되어 있습니다. (건너뜀)"
    elif [ "$(readlink "$DEST" 2>/dev/null)" = "$SRC" ]; then
        log_info "Claude 상태줄 링크가 이미 있습니다. (건너뜀)"
    elif [ -e "$DEST" ] && [ ! -L "$DEST" ]; then
        log_warn "$DEST가 실파일입니다. 내용을 비교·백업한 뒤 직접 바꾸세요. (건너뜀)"
    else
        run_cmd mkdir -p "$HOME/.claude"
        run_cmd ln -sfn "$SRC" "$DEST"
    fi

    if has_command python3; then
        run_cmd python3 - "$HOME/.claude/settings.json" <<'PY'
import json, os, sys
from pathlib import Path
path = Path(sys.argv[1])
data = json.loads(path.read_text()) if path.exists() else {}
want = {"theme": "auto", "statusLine": {"type": "command", "command": "bash ~/.claude/statusline-command.sh"}}
added = [k for k in want if k not in data]
for k in added:
    data[k] = want[k]
if os.environ.get("UBUNTU_DESKTOP") != "1":
    perms = data.setdefault("permissions", {})
    if "defaultMode" not in perms:
        perms["defaultMode"] = "auto"
        added.append("permissions.defaultMode")
if added:
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps(data, indent=2, ensure_ascii=False) + "\n")
print("settings.json 추가:", ", ".join(added) if added else "없음(이미 설정됨)")
PY
    fi
fi

log_success "post_setup.sh 모듈 완료!"
