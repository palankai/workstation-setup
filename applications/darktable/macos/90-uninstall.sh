# Removes the app only: the catalogue and settings in ~/.config/darktable stay
if brew list --cask darktable >/dev/null 2>&1; then brew uninstall --cask darktable; fi
rm -rf /Applications/darktable.app
