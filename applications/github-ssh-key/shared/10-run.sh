# ECDSA P-384: what GitHub recommends since December 2026, and ssh-keygen's own default since OpenSSH 10.7.
# GitHub takes no post-quantum keys yet. -a makes guessing the password of a stolen file slower.
key="$HOME/.ssh/github"
if [ -f "$key" ]; then
    echo "$key: nochange"
    exit 0
fi
if [ ! -t 0 ]; then
    echo "$key: not made; run ws update in a terminal, it asks for a password" >&2
    exit 1
fi

mkdir -p "$HOME/.ssh"
chmod 700 "$HOME/.ssh"
echo "Choose a password for this machine's GitHub key (nothing shows while you type)"
# In a new folder until it's known to have a password
work="$(mktemp -d "$HOME/.ssh/github-new.XXXXXX")"
trap 'rm -rf "$work"' EXIT
ssh-keygen -q -t ecdsa -b 384 -a 100 -C "github $(id -un)@$(uname -n)" -f "$work/key"
if ssh-keygen -y -P '' -f "$work/key" >/dev/null 2>&1; then
    echo "The key needs a password; none was made" >&2
    exit 1
fi
mv "$work/key.pub" "$key.pub"
mv "$work/key" "$key"
echo
echo "Add this public key at https://github.com/settings/ssh/new, as an Authentication Key:"
cat "$key.pub"
