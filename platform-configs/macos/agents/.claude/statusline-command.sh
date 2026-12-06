#!/bin/bash
# Claude Code 상태줄 - 모든 플랫폼 공통 (manifest.json의 statusLine이 이 파일을 가리킴)
# 형식: user@host:경로 | 모델 | effort 수준 | ctx 사용률 | 5h 한도 잔량
# 값이 없는 항목은 숨깁니다. jq가 필요합니다.
input=$(cat)

cwd=$(echo "$input" | jq -r '.workspace.current_dir // .cwd')
model=$(echo "$input" | jq -r '.model.display_name // empty')
effort=$(echo "$input" | jq -r '.effort.level // empty')
used=$(echo "$input" | jq -r '.context_window.used_percentage // empty')
left=$(echo "$input" | jq -r '.rate_limits.five_hour.used_percentage // empty | 100 - .')

printf '\033[01;32m%s@%s\033[00m:\033[01;34m%s\033[00m' "$(whoami)" "$(hostname -s)" "$cwd"
[ -n "$model" ] && printf ' | %s' "$model"
[ -n "$effort" ] && printf ' | effort %s' "$effort"
[ -n "$used" ] && printf ' | ctx %.0f%%' "$used"
[ -n "$left" ] && printf ' | 5h left %.0f%%' "$left"
exit 0
