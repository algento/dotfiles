# macOS zsh environment loaded for all shells (interactive and non-interactive).

# Homebrew (Apple Silicon or Intel)
for _brew_bin in /opt/homebrew/bin/brew /usr/local/bin/brew; do
    if [ -x "$_brew_bin" ]; then
        eval "$("$_brew_bin" shellenv zsh)"
        break
    fi
done
unset _brew_bin

export LANG="${LANG:-ko_KR.UTF-8}"
export GOOGLE_WORKSPACE_CLI_KEYRING_BACKEND="file"

# Shared POSIX environment and PATH helpers
[ -r "$HOME/.config/shell/env.sh" ] && . "$HOME/.config/shell/env.sh"
path_append "/usr/local/bin"
export PATH

# Cargo / Bob env hooks when present
[ -r "$HOME/.cargo/env" ] && . "$HOME/.cargo/env"
[ -r "$HOME/.local/share/bob/env/env.sh" ] && . "$HOME/.local/share/bob/env/env.sh"

# Profile non-interactive environment (optional)
[ -r "$HOME/.config/shell/profile-env.sh" ] && . "$HOME/.config/shell/profile-env.sh"

# Machine-local secrets / overrides (untracked)
[ -r "$HOME/.zshenv.local" ] && . "$HOME/.zshenv.local"
