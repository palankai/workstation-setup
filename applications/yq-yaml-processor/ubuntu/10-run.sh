# https://github.com/mikefarah/yq, as in Homebrew: Ubuntu's own yq is another program, with other expressions
tag="$(github_latest mikefarah/yq)"
bin="$HOME/.local/bin/yq"
if [ -x "$bin" ] && [[ "$("$bin" --version)" == *" $tag" ]]; then
    echo "yq $tag: nochange"
else
    work="$(mktemp -d)"
    trap 'rm -rf "$work"' EXIT
    curl -fsSL "https://github.com/mikefarah/yq/releases/download/$tag/yq_linux_$(dpkg --print-architecture)" -o "$work/yq"
    install -D -m 755 "$work/yq" "$bin"
    echo "yq $tag: installed"
fi
