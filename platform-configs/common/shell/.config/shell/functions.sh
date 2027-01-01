# POSIX-compatible shared interactive shell functions.

# yazi: change shell cwd to the directory exited from yazi (`y`).
y() {
    command -v yazi >/dev/null 2>&1 || {
        printf 'yazi is not installed.\n' >&2
        return 1
    }
    local tmp cwd
    tmp="$(mktemp -t "yazi-cwd.XXXXXX")"
    yazi "$@" --cwd-file="$tmp"
    if cwd="$(command cat -- "$tmp")" && [ -n "$cwd" ] && [ "$cwd" != "$PWD" ]; then
        builtin cd -- "$cwd"
    fi
    rm -f -- "$tmp"
}
