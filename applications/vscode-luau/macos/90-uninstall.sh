if command -v code >/dev/null && code --list-extensions | grep -qix johnnymorganz.luau-lsp; then
    code --uninstall-extension johnnymorganz.luau-lsp
fi
