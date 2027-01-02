#!/bin/sh
# tmux 상태줄용 GPU 사용률 (macOS, Linux NVIDIA의 첫 번째 GPU). 구할 수 없으면 아무것도 출력하지 않는다.
if [ "$(uname -s)" = Darwin ]; then
    /usr/sbin/ioreg -r -d 1 -c IOAccelerator |
        sed -n 's/.*"Device Utilization %"=\([0-9][0-9]*\).*/\1%/p' | head -n 1
elif command -v nvidia-smi >/dev/null 2>&1; then
    nvidia-smi --query-gpu=utilization.gpu --format=csv,noheader,nounits 2>/dev/null |
        awk 'NR == 1 && /^[0-9]/ { print $1 "%" }'
fi
