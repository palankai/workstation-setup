"""Install a macOS app from a pinned .dmg: for apps Homebrew no longer ships because they aren't notarised.

The caller pins the URL, sha256 and version, so nothing unreviewed gets installed. The download is checked
against the sha256 before the image is mounted, and the app inside must report the pinned version.

Idempotent: does nothing when the pinned version is already installed. Refuses to downgrade (apps like
darktable migrate their data forward only) and to replace an app that is running.

    python -m lib.install_from_dmg --url URL --sha256 HEX --app darktable.app --version 5.6.2 [--dest DIR]
"""

import argparse
import hashlib
import plistlib
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

APPLICATIONS = Path("/Applications")


class InstallError(Exception):
    pass


def bundle_version(app: Path) -> str | None:
    """CFBundleShortVersionString of an .app, or None if there's no such app."""
    info = app / "Contents" / "Info.plist"
    if not info.is_file():
        return None
    with info.open("rb") as f:
        return plistlib.load(f).get("CFBundleShortVersionString")


def version_key(version: str) -> tuple[int, ...]:
    """'5.6.2' -> (5, 6, 2); non-numeric parts (like '5.7.0+123~g1a2b') stop the comparison there."""
    parts = []
    for part in version.split("."):
        digits = ""
        for ch in part:
            if not ch.isdigit():
                break
            digits += ch
        if not digits:
            break
        parts.append(int(digits))
        if digits != part:
            break
    return tuple(parts)


def sha256_of(path: Path) -> str:
    h = hashlib.sha256()
    with path.open("rb") as f:
        for chunk in iter(lambda: f.read(1 << 20), b""):
            h.update(chunk)
    return h.hexdigest()


def is_running(app: Path) -> bool:
    """Whether a process is running from inside this app bundle."""
    result = subprocess.run(["pgrep", "-f", f"{app}/Contents/MacOS/"], capture_output=True)
    return result.returncode == 0


def download(url: str, dest: Path) -> None:
    # curl rather than urllib: it uses the system trust store, and doesn't set the quarantine flag
    subprocess.run(
        ["curl", "--fail", "--location", "--proto", "=https", "--proto-redir", "=https",
         "--silent", "--show-error", "--output", str(dest), url],
        check=True,
    )


def install_from_dmg(url: str, sha256: str, app_name: str, version: str,
                     applications: Path = APPLICATIONS) -> str:
    """Install `app_name` at `version` into `applications`; returns a one-line summary."""
    target = applications / app_name
    installed = bundle_version(target)

    if installed == version:
        return f"{app_name} {version} already installed"
    if installed and version_key(installed) > version_key(version):
        raise InstallError(f"{app_name} {installed} is newer than the pinned {version}; not downgrading. "
                           "Bump the pin, or remove the app first.")
    if installed and is_running(target):
        raise InstallError(f"{app_name} is running; quit it and run again")

    with tempfile.TemporaryDirectory(prefix="install-from-dmg-") as tmp:
        tmp = Path(tmp)
        dmg = tmp / "image.dmg"
        print(f"Downloading {url}")
        download(url, dmg)

        actual = sha256_of(dmg)
        if actual != sha256.lower():
            raise InstallError(f"sha256 mismatch for {url}: expected {sha256}, got {actual}")

        mount = tmp / "mount"
        mount.mkdir()
        subprocess.run(
            ["hdiutil", "attach", str(dmg), "-nobrowse", "-readonly", "-noautoopen", "-mountpoint", str(mount)],
            check=True, stdout=subprocess.DEVNULL,
        )
        try:
            source = mount / app_name
            found = bundle_version(source)
            if found is None:
                raise InstallError(f"{app_name} not found in the image")
            if found != version:
                raise InstallError(f"the image has {app_name} {found}, not the pinned {version}")

            # Copy next to the target first, so a failed copy leaves the installed app alone
            staging = applications / f".{app_name}.installing"
            shutil.rmtree(staging, ignore_errors=True)
            subprocess.run(["ditto", str(source), str(staging)], check=True)
        finally:
            subprocess.run(["hdiutil", "detach", str(mount), "-quiet"], check=False)

    old = applications / f".{app_name}.old"
    shutil.rmtree(old, ignore_errors=True)
    if target.exists():
        target.rename(old)
    staging.rename(target)
    shutil.rmtree(old, ignore_errors=True)

    # Downloads made this way aren't quarantined; clear the flag only if something set it anyway
    flagged = subprocess.run(["xattr", "-p", "com.apple.quarantine", str(target)], capture_output=True)
    if flagged.returncode == 0:
        subprocess.run(["xattr", "-dr", "com.apple.quarantine", str(target)], check=True)

    return f"{app_name} {installed} -> {version}" if installed else f"{app_name} {version} installed"


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description="Install a macOS app from a pinned .dmg")
    parser.add_argument("--url", required=True)
    parser.add_argument("--sha256", required=True)
    parser.add_argument("--app", required=True, help="bundle name inside the image, e.g. darktable.app")
    parser.add_argument("--version", required=True, help="the version the app must report")
    parser.add_argument("--dest", type=Path, default=APPLICATIONS, help="install into this folder instead")
    args = parser.parse_args(argv)
    try:
        print(install_from_dmg(args.url, args.sha256, args.app, args.version, args.dest))
    except (InstallError, subprocess.CalledProcessError) as e:
        print(f"error: {e}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
