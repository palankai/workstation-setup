---
stereotype: application
id: github-ssh-key
name: "GitHub SSH Key"
kind: Configuration
description: "GitHub SSH Key, this machine's own key for GitHub, with a password"
tags: [git, github, ssh, security]
dependencies: [git]
homepage: https://docs.github.com/en/authentication/connecting-to-github-with-ssh
---

# GitHub SSH Key

This machine's own SSH key for GitHub, `~/.ssh/github` (ECDSA P-384), next to the YubiKey's.

<https://docs.github.com/en/authentication/connecting-to-github-with-ssh>

## Notes

- The first `ws update` asks for the key's password and makes the key; it's never replaced. An empty password is
  refused. Add the public key it shows at <https://github.com/settings/ssh/new>, as an *Authentication Key*.
- The system can keep the password, unlocked by your login: Ubuntu's login keyring offers it the first time the
  key is used, and macOS's keychain keeps it with `UseKeychain` in the SSH config.
- The YubiKey stays the default: pushing with it, and commits signed with it. This key is for working without it:
  pushing with the key, and commits that aren't signed. Nothing switches between the two yet; Git and SSH don't use
  this key by themselves.
- Uninstalling leaves the key; delete it here and on GitHub by hand.
