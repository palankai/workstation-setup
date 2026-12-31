# https://surrealdb.com/docs/reference/cli/launcher; without a database of its own, official-surreal-db is that
version="$(curl -fsSL https://download.surrealdb.com/cli/launcher/latest.txt)"
bin="$HOME/.local/bin/surreal"
if [ -x "$bin" ] && [[ "$("$bin" --version 2>/dev/null)" == "${version#v} "* ]]; then
    echo "surreal $version: nochange"
else
    mkdir -p "$HOME/.local/bin"
    curl -fsSL https://download.surrealdb.com/cli/launcher/install.sh | sh -s -- --no-db "$HOME/.local/bin"
fi
