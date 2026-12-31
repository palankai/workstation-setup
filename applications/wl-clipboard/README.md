---
stereotype: application
id: wl-clipboard
name: "wl-clipboard"
kind: CLI Tool
description: "wl-clipboard, copy and paste from the terminal on Linux (wl-copy, wl-paste)"
tags: [shell, clipboard, linux]
dependencies: []
fundamental: true
order: 60
homepage: https://github.com/bugaevc/wl-clipboard
---

# wl-clipboard

Copy and paste from the terminal on Linux (`wl-copy`, `wl-paste`), for Wayland desktops, Ubuntu's default.

Ubuntu only. macOS has `pbcopy` and `pbpaste`.

`zshrc` has them as `pbcopy` and `pbpaste` here too; `ubuntu/20-run.sh` links it into the shell.
