# The snap keeps itself current; the .deb doesn't: https://obsidian.md/download
if snap list obsidian >/dev/null 2>&1; then
    echo "Already installed: obsidian"
else
    sudo snap install obsidian --classic
fi
