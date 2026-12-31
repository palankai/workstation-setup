---
stereotype: application
id: zed-editor
name: "Zed"
kind: Desktop App
description: "Zed, multiplayer code editor"
tags: [dev, editor, ai]
dependencies: []
homepage: https://zed.dev/
legacy: components/dev/zed
---

# Zed

Zed, multiplayer code editor.

<https://zed.dev/>

`config/settings.json` and `config/keymap.json` are linked into `~/.config/zed` on every
machine. A change made in Zed changes the file here: commit it to share it. Extensions are
listed under `auto_install_extensions`, because Zed doesn't add the ones you install by hand.
A machine's earlier files stay next to the links as `<name>.before-setup`.
