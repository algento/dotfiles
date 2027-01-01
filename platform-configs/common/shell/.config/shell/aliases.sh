# POSIX-compatible shared interactive aliases.

# bat (better cat)
if command -v bat >/dev/null 2>&1; then
    alias cat='bat'
    alias rcat='command cat'
elif command -v batcat >/dev/null 2>&1; then
    alias bat='batcat'
    alias cat='batcat'
    alias rcat='command cat'
fi

# eza (better ls) — keep plain `ls` for script/parsing safety; use `ll` for rich listing.
if command -v eza >/dev/null 2>&1; then
    alias ll='eza --color=always --long --git --icons=always --no-user'
else
    alias ll='ls -alF'
fi

alias la='ls -A'
alias l='ls -CF'
alias grep='grep --color=auto'
alias fgrep='fgrep --color=auto'
alias egrep='egrep --color=auto'
