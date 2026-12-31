# The prompt's font, from the repository; macOS gets it from Homebrew
mkdir -p "$HOME/.local/share/fonts"
cp "$WORKSTATION_ROOT"/fonts/*.ttf "$HOME/.local/share/fonts/"
fc-cache "$HOME/.local/share/fonts"
