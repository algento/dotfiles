# macOS interactive zsh configuration (no OMZ; pure zsh + Homebrew plugins + Starship).

[[ -o interactive ]] || return

# --- History ---
HISTFILE="${ZDOTDIR:-$HOME}/.zsh_history"
HISTSIZE=10000
SAVEHIST=10000
setopt HIST_IGNORE_DUPS
setopt HIST_IGNORE_ALL_DUPS
setopt HIST_IGNORE_SPACE
setopt HIST_REDUCE_BLANKS
setopt SHARE_HISTORY
setopt APPEND_HISTORY

# --- Navigation & Usability ---
setopt AUTO_CD
setopt AUTO_PUSHD
setopt PUSHD_IGNORE_DUPS
setopt PUSHD_MINUS
setopt COMPLETE_IN_WORD
setopt ALWAYS_TO_END
setopt INTERACTIVE_COMMENTS
setopt NO_BEEP

# Treat `/` as a word separator so Option+Backspace / Ctrl+W deletes one path segment
WORDCHARS='*?_-.[]~=&;!#$%^(){}<>'

# macOS BSD ls colors (Catppuccin Mocha ANSI mapping: blue dirs, pink links, red executables)
export CLICOLOR=1
export LSCOLORS="Exfxcxdxbxegedabagacad"

# --- Key bindings (OMZ-equivalent defaults for pure zsh) ---
bindkey -e
autoload -Uz up-line-or-beginning-search down-line-or-beginning-search edit-command-line
zle -N up-line-or-beginning-search
zle -N down-line-or-beginning-search
zle -N edit-command-line
bindkey "^[[A" up-line-or-beginning-search    # Up arrow: prefix history search
bindkey "^[[B" down-line-or-beginning-search  # Down arrow: prefix history search
bindkey "^[OA" up-line-or-beginning-search
bindkey "^[OB" down-line-or-beginning-search
bindkey "^[[Z" reverse-menu-complete          # Shift-Tab: previous completion
bindkey "^[[3~" delete-char                   # Delete key
bindkey "^[[H" beginning-of-line              # Home
bindkey "^[[F" end-of-line                    # End
bindkey "^[[1;3D" backward-word               # Option+Left
bindkey "^[[1;3C" forward-word                # Option+Right
bindkey "^[[1;5D" backward-word               # Ctrl+Left
bindkey "^[[1;5C" forward-word                # Ctrl+Right
bindkey "^[b" backward-word
bindkey "^[f" forward-word
bindkey "^X^E" edit-command-line              # Ctrl-X Ctrl-E: edit command in $EDITOR

# --- Completion (single compinit) ---
[ -d "$HOME/.docker/completions" ] && fpath=("$HOME/.docker/completions" $fpath)
if [ -n "${HOMEBREW_PREFIX:-}" ] && [ -d "$HOMEBREW_PREFIX/share/zsh/site-functions" ]; then
    fpath=("$HOMEBREW_PREFIX/share/zsh/site-functions" $fpath)
fi
autoload -Uz compinit
compinit -C
zstyle ':completion:*' matcher-list 'm:{a-zA-Z}={A-Za-z}'
zstyle ':completion:*' menu select
zstyle ':completion:*' special-dirs true
zstyle ':completion:*' list-colors \
    'di=1;34:ln=35:so=32:pi=33:ex=31:bd=34;46:cd=34;43:su=30;41:sg=30;46:tw=30;42:ow=30;43' \
    'ma=48;2;49;50;68;38;2;205;214;244'

# --- Shared POSIX shell modules ---
[ -r "$HOME/.config/shell/env.sh" ] && . "$HOME/.config/shell/env.sh"
[ -r "$HOME/.config/shell/aliases.sh" ] && . "$HOME/.config/shell/aliases.sh"
[ -r "$HOME/.config/shell/functions.sh" ] && . "$HOME/.config/shell/functions.sh"
[ -r "$HOME/.config/shell/fzf.sh" ] && . "$HOME/.config/shell/fzf.sh"

# --- Interactive CLI tools ---
command -v fzf >/dev/null 2>&1 && eval "$(fzf --zsh)"
for _fzf_git in \
    "${XDG_CONFIG_HOME:-$HOME/.config}/fzf-git/fzf-git.sh" \
    "$HOME/.oh-my-zsh/custom/fzf-git/fzf-git.sh"; do
    if [ -r "$_fzf_git" ]; then
        source "$_fzf_git"
        break
    fi
done
unset _fzf_git

command -v zoxide >/dev/null 2>&1 && eval "$(zoxide init zsh)"
if command -v thefuck >/dev/null 2>&1; then
    _thefuck_init="$(thefuck --alias 2>/dev/null)" && eval "$_thefuck_init"
    _thefuck_fk="$(thefuck --alias fk 2>/dev/null)" && eval "$_thefuck_fk"
    unset _thefuck_init _thefuck_fk
fi

# --- Profile & machine-local interactive overlays ---
[ -r "$HOME/.config/shell/profile.sh" ] && . "$HOME/.config/shell/profile.sh"
[ -r "$HOME/.config/shell/local.sh" ] && . "$HOME/.config/shell/local.sh"

# --- Prompt (Starship) ---
command -v starship >/dev/null 2>&1 && eval "$(starship init zsh)"

# --- Homebrew Zsh plugins (Catppuccin Mocha; syntax-highlighting must load last) ---
ZSH_AUTOSUGGEST_HIGHLIGHT_STYLE='fg=#6c7086'
_brew_share="${HOMEBREW_PREFIX:-/opt/homebrew}/share"
[ -r "$_brew_share/zsh-autosuggestions/zsh-autosuggestions.zsh" ] && \
    source "$_brew_share/zsh-autosuggestions/zsh-autosuggestions.zsh"
if [ -r "$_brew_share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh" ]; then
    source "$_brew_share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh"
    ZSH_HIGHLIGHT_STYLES[comment]='fg=#6c7086'
    ZSH_HIGHLIGHT_STYLES[alias]='fg=#a6e3a1'
    ZSH_HIGHLIGHT_STYLES[suffix-alias]='fg=#a6e3a1'
    ZSH_HIGHLIGHT_STYLES[global-alias]='fg=#a6e3a1'
    ZSH_HIGHLIGHT_STYLES[function]='fg=#a6e3a1'
    ZSH_HIGHLIGHT_STYLES[command]='fg=#a6e3a1'
    ZSH_HIGHLIGHT_STYLES[precommand]='fg=#a6e3a1,italic'
    ZSH_HIGHLIGHT_STYLES[autodirectory]='fg=#fab387,italic'
    ZSH_HIGHLIGHT_STYLES[single-hyphen-option]='fg=#94e2d5'
    ZSH_HIGHLIGHT_STYLES[double-hyphen-option]='fg=#94e2d5'
    ZSH_HIGHLIGHT_STYLES[back-quoted-argument]='fg=#cba6f7'
    ZSH_HIGHLIGHT_STYLES[builtin]='fg=#a6e3a1'
    ZSH_HIGHLIGHT_STYLES[reserved-word]='fg=#cba6f7'
    ZSH_HIGHLIGHT_STYLES[hashed-command]='fg=#a6e3a1'
    ZSH_HIGHLIGHT_STYLES[commandseparator]='fg=#f38ba8'
    ZSH_HIGHLIGHT_STYLES[command-substitution-delimiter]='fg=#cdd6f4'
    ZSH_HIGHLIGHT_STYLES[command-substitution-delimiter-unquoted]='fg=#cdd6f4'
    ZSH_HIGHLIGHT_STYLES[process-substitution-delimiter]='fg=#cdd6f4'
    ZSH_HIGHLIGHT_STYLES[back-quoted-argument-delimiter]='fg=#f38ba8'
    ZSH_HIGHLIGHT_STYLES[back-double-quoted-argument]='fg=#f38ba8'
    ZSH_HIGHLIGHT_STYLES[back-dollar-quoted-argument]='fg=#f38ba8'
    ZSH_HIGHLIGHT_STYLES[command-substitution-quoted]='fg=#f9e2af'
    ZSH_HIGHLIGHT_STYLES[command-substitution-delimiter-quoted]='fg=#f9e2af'
    ZSH_HIGHLIGHT_STYLES[single-quoted-argument]='fg=#f9e2af'
    ZSH_HIGHLIGHT_STYLES[double-quoted-argument]='fg=#f9e2af'
    ZSH_HIGHLIGHT_STYLES[rc-quote]='fg=#f9e2af'
    ZSH_HIGHLIGHT_STYLES[dollar-quoted-argument]='fg=#f9e2af'
    ZSH_HIGHLIGHT_STYLES[dollar-double-quoted-argument]='fg=#f9e2af'
    ZSH_HIGHLIGHT_STYLES[assign]='fg=#cdd6f4'
    ZSH_HIGHLIGHT_STYLES[named-fd]='fg=#cdd6f4'
    ZSH_HIGHLIGHT_STYLES[numeric-fd]='fg=#cdd6f4'
    ZSH_HIGHLIGHT_STYLES[unknown-token]='fg=#f38ba8,bold'
    ZSH_HIGHLIGHT_STYLES[path]='fg=#cdd6f4,underline'
    ZSH_HIGHLIGHT_STYLES[path_pathseparator]='fg=#f38ba8,underline'
    ZSH_HIGHLIGHT_STYLES[path_prefix]='fg=#cdd6f4,underline'
    ZSH_HIGHLIGHT_STYLES[path_prefix_pathseparator]='fg=#f38ba8,underline'
    ZSH_HIGHLIGHT_STYLES[globbing]='fg=#cdd6f4'
    ZSH_HIGHLIGHT_STYLES[history-expansion]='fg=#cba6f7'
    ZSH_HIGHLIGHT_STYLES[redirection]='fg=#cdd6f4'
    ZSH_HIGHLIGHT_STYLES[arg0]='fg=#cdd6f4'
    ZSH_HIGHLIGHT_STYLES[default]='fg=#cdd6f4'
    ZSH_HIGHLIGHT_STYLES[cursor]='fg=#cdd6f4'
fi
unset _brew_share
