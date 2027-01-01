# POSIX-compatible fzf + fd + preview configuration shared by bash and zsh.

if command -v fd >/dev/null 2>&1; then
    _dot_fd="fd"
elif command -v fdfind >/dev/null 2>&1; then
    _dot_fd="fdfind"
else
    _dot_fd=""
fi

if [ -n "$_dot_fd" ]; then
    export FZF_DEFAULT_COMMAND="$_dot_fd --hidden --strip-cwd-prefix --exclude .git"
    export FZF_CTRL_T_COMMAND="$FZF_DEFAULT_COMMAND"
    export FZF_ALT_C_COMMAND="$_dot_fd --type=d --hidden --strip-cwd-prefix --exclude .git"

    _fzf_compgen_path() {
        "$_dot_fd" --hidden --exclude .git . "$1"
    }

    _fzf_compgen_dir() {
        "$_dot_fd" --type=d --hidden --exclude .git . "$1"
    }
fi

# fzf theme (Catppuccin Mocha)
export FZF_DEFAULT_OPTS="\
--color=bg+:#313244,bg:#1E1E2E,spinner:#F5E0DC,hl:#F38BA8 \
--color=fg:#CDD6F4,header:#F38BA8,info:#CBA6F7,pointer:#F5E0DC \
--color=marker:#B4BEFE,fg+:#CDD6F4,prompt:#CBA6F7,hl+:#F38BA8 \
--color=selected-bg:#45475A,border:#313244"

# fzf previewer (eza + bat)
_dot_fzf_preview="if [ -d {} ]; then eza --tree --color=always {} | head -200; else bat -n --color=always --line-range :500 {}; fi"
export FZF_CTRL_T_OPTS="--preview '$_dot_fzf_preview'"
export FZF_ALT_C_OPTS="--preview 'eza --tree --color=always {} | head -200'"

_fzf_comprun() {
    local command="$1"
    shift

    case "$command" in
        z)            fzf --preview 'eza --tree --color=always {} | head -200' "$@" ;;
        export|unset) fzf --preview "eval 'echo \$'{}" "$@" ;;
        ssh)          fzf --preview 'dig {}' "$@" ;;
        *)            fzf --preview "$_dot_fzf_preview" "$@" ;;
    esac
}
