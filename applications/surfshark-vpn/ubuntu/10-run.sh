# https://surfshark.com/download/linux: the installer adds Surfshark's apt repository, so apt upgrade keeps it current
if dpkg-query -W -f '${Status}' surfshark 2>/dev/null | grep -q '^install ok installed$'; then
    echo "Already installed: surfshark"
else
    work="$(mktemp -d)"
    trap 'rm -rf "$work"' EXIT
    curl -fsSL https://downloads.surfshark.com/linux/debian-install.sh -o "$work/install.sh"
    sh "$work/install.sh"
fi
