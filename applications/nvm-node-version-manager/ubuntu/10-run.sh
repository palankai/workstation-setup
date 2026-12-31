# https://github.com/nvm-sh/nvm: into ~/.nvm, where dotfiles/zshrc loads it from
tag="$(github_latest nvm-sh/nvm)"
if [ "$(git -C "$HOME/.nvm" describe --tags --exact-match 2>/dev/null)" = "$tag" ]; then
    echo "nvm $tag: nochange"
else
    mkdir -p "$HOME/.nvm"
    # PROFILE: leave the shell's own files alone
    curl -fsSL "https://raw.githubusercontent.com/nvm-sh/nvm/$tag/install.sh" | NVM_DIR="$HOME/.nvm" PROFILE=/dev/null bash
fi
