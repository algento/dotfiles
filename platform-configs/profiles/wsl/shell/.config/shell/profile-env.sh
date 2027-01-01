# WSL profile non-interactive environment variables & PATH additions.

path_prepend "$HOME/.wsl/bin"
if [ -x "$HOME/.wsl/bin/open" ]; then
    export BROWSER="$HOME/.wsl/bin/open"
fi

if [ -d "$HOME/.pyenv" ]; then
    export PYENV_ROOT="$HOME/.pyenv"
    path_prepend "$PYENV_ROOT/bin"
fi

export PATH
