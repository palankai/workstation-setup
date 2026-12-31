# https://www.yubico.com/products/yubico-authenticator/: a folder with the app, there's no package
gpg_through_pcscd
version="$(github_latest Yubico/yubioath-flutter)"
dir="$HOME/opt/applications/yubico-authenticator"
if [ "$(cat "$dir/version" 2>/dev/null)" = "$version" ]; then
    echo "Yubico Authenticator $version: nochange"
    # The desktop entry has the folder's path in it
    entry="$HOME/.local/share/applications/com.yubico.yubioath.desktop"
    grep -qsF "$dir/" "$entry" || "$dir/desktop_integration.sh" --install
else
    case "$(dpkg --print-architecture)" in amd64) arch=x64 ;; *) arch=arm64 ;; esac
    work="$(mktemp -d)"
    trap 'rm -rf "$work"' EXIT
    curl -fsSL "https://github.com/Yubico/yubioath-flutter/releases/download/$version/yubico-authenticator-$version-linux-$arch.tar.gz" | tar -xz -C "$work" --strip-components=1
    echo "$version" > "$work/version"
    chmod 755 "$work"
    rm -rf "$dir"
    mkdir -p "$(dirname "$dir")" "$HOME/.local/share/applications"
    cp -r "$work" "$dir"
    "$dir/desktop_integration.sh" --install
    echo "Yubico Authenticator $version: installed"
fi
