# Linux interactive & non-interactive bash configuration.
# Initialization order is preserved for ble.sh compatibility:
#   env -> ble.sh (--noattach) -> interactive tools -> starship -> ble-attach

# --- Non-interactive environment (available over SSH commands too) ---
if [ -x /home/linuxbrew/.linuxbrew/bin/brew ]; then
    eval "$(/home/linuxbrew/.linuxbrew/bin/brew shellenv bash)"
fi

[ -r "$HOME/.config/shell/env.sh" ] && . "$HOME/.config/shell/env.sh"
[ -r "$HOME/.config/shell/profile-env.sh" ] && . "$HOME/.config/shell/profile-env.sh"

# [1] Load ble.sh before interactive prompt setup; attach happens at the end.
if [[ $- == *i* ]] && [ -r "$HOME/.local/share/blesh/ble.sh" ]; then
    source "$HOME/.local/share/blesh/ble.sh" --noattach
fi

# Stop here for non-interactive shells
case $- in
    *i*) ;;
      *) return ;;
esac

# --- History & shell options ---
HISTCONTROL=ignoreboth
shopt -s histappend
HISTSIZE=10000
HISTFILESIZE=20000
shopt -s checkwinsize

[ -x /usr/bin/lesspipe ] && eval "$(SHELL=/bin/sh lesspipe)"

# --- Color defaults ---
if [ -x /usr/bin/dircolors ]; then
    test -r "$HOME/.dircolors" && eval "$(dircolors -b "$HOME/.dircolors")" || eval "$(dircolors -b)"
    alias ls='ls --color=auto'
    alias grep='grep --color=auto'
    alias fgrep='fgrep --color=auto'
    alias egrep='egrep --color=auto'
fi

# --- Programmable bash completion ---
if ! shopt -oq posix; then
    if [ -r /usr/share/bash-completion/bash_completion ]; then
        . /usr/share/bash-completion/bash_completion
    elif [ -r /etc/bash_completion ]; then
        . /etc/bash_completion
    fi
fi

# --- Shared POSIX shell modules ---
[ -r "$HOME/.config/shell/aliases.sh" ] && . "$HOME/.config/shell/aliases.sh"
[ -r "$HOME/.config/shell/functions.sh" ] && . "$HOME/.config/shell/functions.sh"
[ -r "$HOME/.config/shell/fzf.sh" ] && . "$HOME/.config/shell/fzf.sh"

# --- Interactive CLI tools ---
command -v fzf >/dev/null 2>&1 && eval "$(fzf --bash)"
if [ -r "${XDG_CONFIG_HOME:-$HOME/.config}/fzf-git/fzf-git.sh" ]; then
    source "${XDG_CONFIG_HOME:-$HOME/.config}/fzf-git/fzf-git.sh"
fi
command -v zoxide >/dev/null 2>&1 && eval "$(zoxide init bash)"
if command -v thefuck >/dev/null 2>&1; then
    _thefuck_init="$(thefuck --alias 2>/dev/null)" && eval "$_thefuck_init"
    _thefuck_fk="$(thefuck --alias fk 2>/dev/null)" && eval "$_thefuck_fk"
    unset _thefuck_init _thefuck_fk
fi

# --- Profile & machine-local interactive overlays ---
[ -r "$HOME/.config/shell/profile.sh" ] && . "$HOME/.config/shell/profile.sh"
[ -r "$HOME/.config/shell/local.sh" ] && . "$HOME/.config/shell/local.sh"
[ -r "$HOME/.bash_aliases" ] && . "$HOME/.bash_aliases"

# [2] Prompt (Starship)
command -v starship >/dev/null 2>&1 && eval "$(starship init bash)"

# [3] Attach ble.sh after Starship prompt is initialized
if [[ ${BLE_VERSION-} ]]; then
    ble-attach
fi
