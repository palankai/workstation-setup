# The database as `surreal-db`, as in SurrealDB's Homebrew tap; `surreal` is the CLI, official-surreal-cli
version="$(curl -fsSL https://download.surrealdb.com/latest.txt)"
bin="$HOME/.local/bin/surreal-db"
if [ -x "$bin" ] && [[ "$("$bin" version 2>/dev/null)" == *"${version#v}"* ]]; then
    echo "surreal-db $version: nochange"
else
    work="$(mktemp -d)"
    trap 'rm -rf "$work"' EXIT
    curl -fsSL "https://download.surrealdb.com/$version/surreal-$version.linux-$(dpkg --print-architecture).tgz" | tar -xz -C "$work"
    install -D -m 755 "$work/surreal" "$bin"
    echo "surreal-db $version: installed"
fi
