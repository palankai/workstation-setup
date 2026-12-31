# Names are lowercase, because Linux tells Git and git apart. Renames what older versions of this step made:
# lowercase_folder <parent> <old name>
lowercase_folder() {
    local new="$(echo "$2" | tr '[:upper:]' '[:lower:]')"
    if ls "$1" | grep -qx "$2"; then
        if ls "$1" | grep -qx "$new"; then
            echo "$1 has both $2 and $new; merge them by hand" >&2
            return 1
        fi
        # Not Homebrew's mv: GNU's refuses this on a disk that ignores case
        /bin/mv "$1/$2" "$1/$new"
        echo "$1/$2: renamed to $new"
    fi
    mkdir -p "$1/$new"
}

mkdir -p "$HOME/opt"
lowercase_folder "$HOME/opt" Applications
mkdir -p $HOME/opt/src
lowercase_folder "$HOME" Local
lowercase_folder "$HOME" Git
mkdir -p $HOME/.local/bin
