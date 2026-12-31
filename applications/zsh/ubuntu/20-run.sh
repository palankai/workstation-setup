# Ubuntu starts with bash; the change shows after the next login
user="$(id -un)"
zsh="$(command -v zsh)"
if [ "$(getent passwd "$user" | cut -d: -f7)" != "$zsh" ]; then
    sudo chsh -s "$zsh" "$user"
    echo "Log out and in again to get zsh"
fi
