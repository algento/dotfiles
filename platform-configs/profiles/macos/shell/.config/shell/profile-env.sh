# macOS profile non-interactive environment variables & PATH additions.

_brew_prefix="${HOMEBREW_PREFIX:-/opt/homebrew}"

# Conda (miniforge3)
if [ -d "$HOME/miniforge3" ]; then
    export CONDA_HOME="$HOME/miniforge3"
    path_prepend "$CONDA_HOME/bin"
fi

# C/C++ (Homebrew LLVM, ccache, vcpkg)
if [ -d "$_brew_prefix/opt/llvm/bin" ]; then
    path_prepend "$_brew_prefix/opt/llvm/bin"
    export LDFLAGS="-L$_brew_prefix/opt/llvm/lib${LDFLAGS:+ $LDFLAGS}"
    export CPPFLAGS="-I$_brew_prefix/opt/llvm/include${CPPFLAGS:+ $CPPFLAGS}"
fi
path_prepend "$_brew_prefix/opt/ccache/libexec"
[ -d "$HOME/vcpkg" ] && export VCPKG_ROOT="$HOME/vcpkg"

# LaTeX (TeX Live)
for _texbin in /usr/local/texlive/*/bin/universal-darwin; do
    [ -d "$_texbin" ] && path_append "$_texbin"
done
unset _texbin

# Tmuxifier, Obsidian vault, Antigravity
path_append "$HOME/.tmux/plugins/tmuxifier/bin"
[ -d "$HOME/Github/docs/sejong-wiki" ] && export MY_VAULT="$HOME/Github/docs/sejong-wiki"
path_prepend "$HOME/.antigravity/antigravity/bin"
path_prepend "$HOME/.antigravity-ide/antigravity-ide/bin"

unset _brew_prefix
export PATH
