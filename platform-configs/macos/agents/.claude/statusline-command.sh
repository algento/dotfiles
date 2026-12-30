#!/bin/bash
# 공용 상태줄 스크립트 (Claude Code · Antigravity CLI 공용)
# 형식: host:폴더 (git브랜치*) | 세션 | 모델 | effort | ctx 사용량 | 한도·쿼터
# 값이 없는 항목은 숨깁니다. jq가 필요합니다.
input=$(cat)

command -v jq >/dev/null 2>&1 || { echo "statusline: jq not found"; exit 0; }

IFS=$'\x1f' read -r session_name session_id cwd wt_branch model effort ctx_used five_left week_left agy_quota < <(
  echo "$input" | jq -r '
  def remaining_pct: if type == "number" then (100 - . | round) else "" end;
  [
    (.session_name // .conversation_title // ""),
    (.session_id // .conversation_id // ""),
    (.workspace.current_dir // .cwd // ""),
    (.worktree.branch // ""),
    (.model.display_name // .model.id // ""),
    (.effort.level // .model.effort // ""),
    (.context_window.used_percentage // ""),
    (.rate_limits.five_hour.used_percentage | remaining_pct),
    (.rate_limits.seven_day.used_percentage | remaining_pct),
    (
      if (.quota | type) == "object" then
        [
          .quota | to_entries[]
          | select((.value.disabled // false) | not)
          | select(.value.remaining_fraction != null)
          | "\(.key)=\((.value.remaining_fraction * 100) | round)=\(.value.reset_in_seconds // "")"
        ] | join(",")
      else "" end
    )
  ] | map(tostring) | join("\u001f")' 2>/dev/null
)

RST=$'\033[0m'
DIM=$'\033[2m'
GREEN=$'\033[32m'
YELLOW=$'\033[33m'
RED=$'\033[31m'
BLUE=$'\033[34m'
CYAN=$'\033[36m'
MAGENTA=$'\033[35m'
GRAY=$'\033[90m'

# 사용률 기준 색상 (낮을수록 여유)
color_used() {
  local v="$1"
  if [ "$v" -ge 80 ]; then printf '%s' "$RED"
  elif [ "$v" -ge 50 ]; then printf '%s' "$YELLOW"
  else printf '%s' "$GREEN"; fi
}

# 잔여율 기준 색상 (높을수록 여유)
color_left() {
  local v="$1"
  if [ "$v" -le 20 ]; then printf '%s' "$RED"
  elif [ "$v" -le 50 ]; then printf '%s' "$YELLOW"
  else printf '%s' "$GREEN"; fi
}

# 초 단위 리셋 시간을 간결하게 변환 (예: 6d, 3h15m, 45m)
fmt_reset() {
  local s="$1"
  [ -z "$s" ] && return
  if [ "$s" -ge 86400 ]; then
    printf '%dd' $(( (s + 43200) / 86400 ))
  elif [ "$s" -ge 3600 ]; then
    local h=$(( s / 3600 ))
    local m=$(( (s % 3600) / 60 ))
    if [ "$m" -gt 0 ]; then printf '%dh%dm' "$h" "$m"
    else printf '%dh' "$h"; fi
  elif [ "$s" -ge 60 ]; then
    printf '%dm' $(( s / 60 ))
  else
    printf '%ds' "$s"
  fi
}

parts=()

# 1. 호스트:폴더 + git 브랜치/변경 여부
if [ -n "$cwd" ]; then
  dir_name=$(basename "$cwd")
  [ "$cwd" = "$HOME" ] && dir_name="~"
  loc="${BLUE}$(hostname -s 2>/dev/null || hostname):${dir_name}${RST}"

  branch="$wt_branch"
  if [ -z "$branch" ] && command -v git >/dev/null 2>&1; then
    branch=$(git -C "$cwd" --no-optional-locks rev-parse --abbrev-ref HEAD 2>/dev/null)
  fi
  if [ -n "$branch" ]; then
    dirty=""
    if command -v git >/dev/null 2>&1; then
      if [ -n "$(git -C "$cwd" --no-optional-locks status --porcelain --ignore-submodules=dirty 2>/dev/null | head -n 1)" ]; then
        dirty="*"
      fi
    fi
    loc="${loc} ${MAGENTA}(${branch}${dirty})${RST}"
  fi
  parts+=("$loc")
fi

# 2. 현재 세션 (이름 우선, 24자 초과 시 축약, 없으면 ID 앞 8자리)
if [ -n "$session_name" ]; then
  if [ "${#session_name}" -gt 24 ]; then
    session_name="${session_name:0:23}…"
  fi
  parts+=("${DIM}${session_name}${RST}")
elif [ -n "$session_id" ]; then
  parts+=("${DIM}#${session_id:0:8}${RST}")
fi

# 3. 모델
[ -n "$model" ] && parts+=("${CYAN}${model}${RST}")

# 4. effort (모델 표시명에 이미 포함돼 있으면 중복 생략)
if [ -n "$effort" ]; then
  model_lc=$(printf '%s' "$model" | tr '[:upper:]' '[:lower:]')
  effort_lc=$(printf '%s' "$effort" | tr '[:upper:]' '[:lower:]')
  case "$model_lc" in
    *"($effort_lc)"*) ;;
    *)
      case "$effort_lc" in
        low) ec="$GRAY" ;;
        medium) ec="$BLUE" ;;
        high) ec="$MAGENTA" ;;
        *) ec="$YELLOW" ;;
      esac
      parts+=("${ec}${effort}${RST}")
      ;;
  esac
fi

# 5. 컨텍스트 윈도우 사용량
if [ -n "$ctx_used" ]; then
  u=$(printf '%.0f' "$ctx_used" 2>/dev/null)
  if [ -n "$u" ]; then
    parts+=("ctx $(color_used "$u")${u}%${RST}")
  fi
fi

# 6. 한도/쿼터 (Claude Code rate_limits + Antigravity CLI quota)
limits=""
if [ -n "$five_left" ]; then
  limits="5h left $(color_left "$five_left")${five_left}%${RST}"
fi
if [ -n "$week_left" ]; then
  limits="${limits:+$limits }weekly left $(color_left "$week_left")${week_left}%${RST}"
fi
if [ -n "$agy_quota" ]; then
  model_lc=$(printf '%s' "$model" | tr '[:upper:]' '[:lower:]')
  want_prefix=""
  if [ -n "$model_lc" ]; then
    case "$model_lc" in
      *gemini*) want_prefix="gemini-" ;;
      *) want_prefix="3p-" ;;
    esac
  fi

  IFS=',' read -r -a qentries <<< "$agy_quota"
  matched_quota=""
  all_quota=""
  for qe in "${qentries[@]}"; do
    IFS='=' read -r qk qrem qsec <<< "$qe"
    [ -z "$qrem" ] && continue
    qlabel="${qk#gemini-}"
    qlabel="${qlabel#3p-}"
    qlabel="${qlabel#claude-}"
    qreset=$(fmt_reset "$qsec")
    qitem="${qlabel} left $(color_left "$qrem")${qrem}%${RST}"
    [ -n "$qreset" ] && qitem="${qitem}${DIM}(${qreset})${RST}"
    all_quota="${all_quota:+$all_quota }${qitem}"
    if [ -n "$want_prefix" ]; then
      case "$qk" in
        "${want_prefix}"*) matched_quota="${matched_quota:+$matched_quota }${qitem}" ;;
      esac
    fi
  done
  if [ -n "$matched_quota" ]; then
    limits="${limits:+$limits }${matched_quota}"
  else
    limits="${limits:+$limits }${all_quota}"
  fi
fi
[ -n "$limits" ] && parts+=("$limits")

out=""
for p in "${parts[@]}"; do
  out="${out:+$out ${DIM}|${RST} }$p"
done
printf '%s\n' "$out"
exit 0
