# macOS profile interactive shell hooks.

if [ -n "${CONDA_HOME:-}" ] && [ -r "$CONDA_HOME/etc/profile.d/conda.sh" ]; then
    . "$CONDA_HOME/etc/profile.d/conda.sh"
fi
