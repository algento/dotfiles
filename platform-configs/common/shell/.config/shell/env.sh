# POSIX-compatible shared environment variables and PATH helpers.
# Loaded by both macOS (zsh) and Linux (bash), including non-interactive shells.

path_prepend() {
    [ -d "$1" ] || return 0
    case ":$PATH:" in
        *":$1:"*) ;;
        *) PATH="$1:$PATH" ;;
    esac
}

path_append() {
    [ -d "$1" ] || return 0
    case ":$PATH:" in
        *":$1:"*) ;;
        *) PATH="$PATH:$1" ;;
    esac
}

export XDG_CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"
export EDITOR="nvim"
export VISUAL="nvim"
export BAT_THEME="Catppuccin Mocha"

# Common user-space tool paths (arch/OS independent)
path_prepend "$HOME/bin"
path_prepend "$HOME/.local/bin"
path_prepend "$HOME/.cargo/bin"
path_append "$HOME/.local/share/bob/nvim-bin"
# macOS에서 bob을 새로 설치하면 이 경로를 씁니다.
path_append "$HOME/Library/Application Support/bob/nvim-bin"
export PATH
