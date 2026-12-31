"""darktable from its GitHub release: Homebrew disabled the cask (not notarised) on 2026-09-01.

To upgrade: take the arm64 .dmg's sha256 from the release notes (GitHub shows the same as the asset's digest),
read the notes, then bump the three values below.
"""

from lib.install_from_dmg import install_from_dmg

VERSION = "5.6.2"
URL = f"https://github.com/darktable-org/darktable/releases/download/release-{VERSION}/darktable-{VERSION}-arm64.dmg"
SHA256 = "6ff88e58a2a59cb07b0a1502fea7205e68cd783380a33a3ce7bda68ec29def0c"

print(install_from_dmg(URL, SHA256, "darktable.app", VERSION))
