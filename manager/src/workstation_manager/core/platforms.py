"""Which system this machine runs: an application's steps are in a folder per platform, plus a shared one."""

import os
import sys
from pathlib import Path

PLATFORMS = ("macos", "ubuntu")
# Steps for every platform the application is on
SHARED = "shared"
# Overrides the detection, to see another platform's plan: WORKSTATION_PLATFORM=ubuntu ws plan
PLATFORM_VARIABLE = "WORKSTATION_PLATFORM"


class PlatformError(Exception):
    pass


def current_platform() -> str:
    name = os.environ.get(PLATFORM_VARIABLE) or _detect()
    if name not in PLATFORMS:
        raise PlatformError(f"Unsupported platform '{name}', expected one of {', '.join(PLATFORMS)}")
    return name


def _detect() -> str:
    if sys.platform == "darwin":
        return "macos"
    release = Path("/etc/os-release")
    if release.is_file():
        for line in release.read_text().splitlines():
            if line.startswith("ID="):
                return line.removeprefix("ID=").strip("\"'")
    return sys.platform
