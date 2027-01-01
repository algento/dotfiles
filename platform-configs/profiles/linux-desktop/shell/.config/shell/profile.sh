# Linux desktop profile interactive shell hooks.

if command -v pyenv >/dev/null 2>&1; then
    eval "$(pyenv init - bash)"
fi
