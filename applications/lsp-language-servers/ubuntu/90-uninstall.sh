sudo apt-get remove -y terraform-ls
npm uninstall --global --prefix "$HOME/.local" \
    pyright yaml-language-server typescript typescript-language-server @tailwindcss/language-server
rm -f "$HOME/.local/bin/jq-lsp" "$HOME/.local/bin/docker-language-server" "$HOME/.local/bin/kotlin-lsp"
rm -rf "$HOME/.local/share/language-servers"
