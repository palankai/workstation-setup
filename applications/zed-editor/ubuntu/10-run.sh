# https://zed.dev/docs/linux: into ~/.local; it updates itself
if [ -x "$HOME/.local/bin/zed" ]; then
    echo "Already installed: zed"
else
    curl -fsSL https://zed.dev/install.sh | sh
fi
