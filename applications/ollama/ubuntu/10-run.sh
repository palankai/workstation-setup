# https://ollama.com/download/linux: a service, on http://127.0.0.1:11434. The installer also does the upgrade.
tag="$(github_latest ollama/ollama)"
current="$(ollama --version 2>/dev/null | grep -oE '[0-9]+\.[0-9]+\.[0-9]+[^ ]*' | tail -n 1 || true)"
if [ "$current" = "${tag#v}" ]; then
    echo "ollama $current: nochange"
else
    curl -fsSL https://ollama.com/install.sh | OLLAMA_VERSION="${tag#v}" sh
fi
