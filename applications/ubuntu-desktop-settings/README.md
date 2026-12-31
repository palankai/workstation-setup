---
stereotype: application
id: ubuntu-desktop-settings
name: "Ubuntu Desktop Settings"
kind: Setup
description: "Ubuntu Desktop Settings, generic GNOME settings: four fixed workspaces, window buttons on the left"
tags: [system, settings, linux]
dependencies: []
---

# Ubuntu Desktop Settings

Generic GNOME settings: four fixed workspaces, window buttons on the left.

Ubuntu only. macOS has `macos-settings`.

`config/gtk-*.css` gives the window buttons the Mac's colours, linked as `~/.config/gtk-*/gtk.css`. Only apps using GTK
follow it, and GNOME doesn't support custom styles: if an update breaks the buttons, remove those links.
