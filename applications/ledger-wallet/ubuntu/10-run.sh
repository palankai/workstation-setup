# Ledger has only an AppImage for Linux (amd64). It's unpacked into /opt/ledger-wallet, owned by root: then the app's
# sandbox works, which it doesn't as an AppImage on Ubuntu, and other programs can't change the wallet.
# It can't update itself there; this step does it.
dir=/opt/ledger-wallet
version="$(curl -fsSL https://download.live.ledger.com/latest-linux.yml | sed -n 's/^version: //p')"
[[ "$version" =~ ^[0-9]+(\.[0-9]+)+$ ]] || { echo "Ledger's latest version wasn't found: '$version'" >&2; exit 1; }
if [ "$(cat $dir/version 2>/dev/null)" = "$version" ]; then
    echo "Ledger Wallet $version: nochange"
    exit 0
fi

work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
file="ledger-live-desktop-$version-linux-x86_64.AppImage"
curl -fsSL "https://download.live.ledger.com/$file" -o "$work/$file"
# Ledger publishes the checksums on another server
sum="$(curl -fsSL "https://resources.live.ledger.app/public_resources/signatures/ledger-live-desktop-$version.sha512sum" | grep -F "$file" | cut -d' ' -f1)"
[ "${#sum}" -eq 128 ] || { echo "No checksum for $file" >&2; exit 1; }
echo "$sum  $work/$file" | sha512sum --check --quiet
chmod +x "$work/$file"
(cd "$work" && "./$file" --appimage-extract >/dev/null)

sudo bash -c '
    set -e
    dir=$1 unpacked=$2 app=$3 version=$4
    rm -rf $dir
    mkdir -p $dir
    cp -r $unpacked/. $dir/
    chown -R root:root $dir
    chmod 755 $dir
    chmod 4755 $dir/chrome-sandbox
    install -m 644 "$app/ubuntu/ledger-wallet.desktop" -D /usr/local/share/applications/ledger-wallet.desktop
    # Lets the person at the machine use the device
    install -m 644 "$app/ubuntu/20-ledger.rules" /etc/udev/rules.d/20-ledger.rules
    udevadm control --reload-rules && udevadm trigger || true
    echo $version > $dir/version
' ledger "$dir" "$work/squashfs-root" "$APP_DIR" "$version"
echo "Ledger Wallet $version: installed"
