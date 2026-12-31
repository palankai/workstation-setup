# docker without sudo. The docker group is as good as root: any program I run can use it, with no password or YubiKey.
user="$(id -un)"
if id -nG "$user" | tr ' ' '\n' | grep -qx docker; then
    echo "$user is in the docker group: nochange"
else
    sudo usermod -aG docker "$user"
    echo "Log out and in again to use docker without sudo"
fi
