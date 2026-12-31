sudo apt-get remove -y bat
if [ -L "$HOME/.local/bin/bat" ]; then rm "$HOME/.local/bin/bat"; fi
