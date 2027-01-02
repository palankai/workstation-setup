---
stereotype: application
id: vscode-luau
name: "Luau for VS Code"
kind: VS Code Extension
description: "Luau Language Server extension for VS Code, to edit Roblox scripts"
tags: [dev, editor, games]
dependencies: [vscode]
homepage: https://github.com/JohnnyMorganz/luau-lsp
---

# Luau for VS Code

Luau Language Server extension for VS Code, to edit Roblox scripts kept on disk by Studio's Script Sync.

<https://github.com/JohnnyMorganz/luau-lsp>

## Notes

By hand, for completions that know the open place:

- VS Code's user settings: `"luau-lsp.studioPlugin.enabled": true`
- In Studio, install the
  [companion plugin](https://create.roblox.com/store/asset/10913122509/Luau-Language-Server-Companion), then press
  Connect in its ribbon

Zed's Luau extension has the same switch (`plugin.enabled`), but its proxy (0.1.0) lacks the endpoint that matches
Script Sync's files to the place: <https://github.com/4teapo/luau-lsp-proxy/pull/1>. Both use port 3667, so leave
it off in Zed.
