# Zed's settings and shortcuts, the same on every machine. Zed writes through the links,
# so a change made in Zed shows up in this repository.
mkdir -p "$HOME/.config/zed"
for name in settings.json keymap.json; do
    link="$HOME/.config/zed/$name"
    if [ -e "$link" ] && [ ! -L "$link" ]; then
        if [ -e "$link.before-setup" ]; then
            echo "$link is a real file and $link.before-setup exists already; move one away first" >&2
            exit 1
        fi
        mv "$link" "$link.before-setup"
        echo "Kept the earlier file as $link.before-setup"
    fi
    ln -sfn "$APP_DIR/config/$name" "$link"
done
