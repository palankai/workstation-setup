# Into ~/.pyenv, where dotfiles/zprofile and zshrc expect it
root="$HOME/.pyenv"
for repository in pyenv pyenv-virtualenv; do
    folder="$root"
    [ "$repository" = pyenv ] || folder="$root/plugins/$repository"
    if [ -d "$folder/.git" ]; then
        git -C "$folder" pull --quiet --ff-only
    else
        git clone --quiet "https://github.com/pyenv/$repository.git" "$folder"
    fi
    echo "$repository: $(git -C "$folder" log -1 --format=%cs)"
done
