# Four workspaces, always; by default GNOME adds and removes them as needed
gsettings set org.gnome.mutter dynamic-workspaces false
gsettings set org.gnome.desktop.wm.preferences num-workspaces 4

# Window buttons on the left, in the Mac's order
gsettings set org.gnome.desktop.wm.preferences button-layout 'close,minimize,maximize:'

# ...and in the Mac's colours, in apps that use GTK
for version in 3.0 4.0; do
    link="$HOME/.config/gtk-$version/gtk.css"
    mkdir -p "$(dirname "$link")"
    if [ -e "$link" ] && [ ! -L "$link" ]; then
        echo "$link is a real file, not a link; move it away first" >&2
        exit 1
    fi
    ln -sfn "$APP_DIR/config/gtk-$version.css" "$link"
done
