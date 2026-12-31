# It was opt/Applications; Linux tells the two apart
if ls "$HOME/opt" 2>/dev/null | grep -qx Applications; then
    if ls "$HOME/opt" | grep -qx applications; then
        echo "$HOME/opt has both Applications and applications; merge them by hand" >&2
        exit 1
    fi
    # Not Homebrew's mv: GNU's refuses this on a disk that ignores case
    /bin/mv "$HOME/opt/Applications" "$HOME/opt/applications"
    echo "$HOME/opt/Applications: renamed to applications"
fi
mkdir -p $HOME/opt/applications
mkdir -p $HOME/opt/src
mkdir -p $HOME/Local
mkdir -p $HOME/Git
mkdir -p $HOME/.local/bin
