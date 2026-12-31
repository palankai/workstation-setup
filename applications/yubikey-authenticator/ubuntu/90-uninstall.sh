dir="$HOME/opt/Applications/yubico-authenticator"
if [ -d "$dir" ]; then
    "$dir/desktop_integration.sh" --uninstall
    rm -rf "$dir"
fi
