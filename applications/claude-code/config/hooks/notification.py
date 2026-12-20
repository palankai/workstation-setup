#!/usr/bin/env -S uv run --script
# /// script
# requires-python = ">=3.11"
# dependencies = []
# ///
"""Notification hook: show a desktop notification when Claude Code sends one.

The types that wait for the user get the stronger sound and stay on screen.
"""

import json
import sys
from pathlib import Path

from desktop_notification import SOUND_DONE, SOUND_QUESTION, send_notification

WAITING_TYPES = {
    "permission_prompt",
    "idle_prompt",
    "elicitation_dialog",
    "elicitation_url_dialog",
    "agent_needs_input",
}


def main():
    try:
        input_data = json.load(sys.stdin)
        message = input_data.get("message") or "Your agent needs your input"
        # Skip the generic idle message
        if message != "Claude is waiting for your input":
            waiting = input_data.get("notification_type") in WAITING_TYPES
            send_notification(
                title="Claude Code",
                message=message,
                subtitle=Path(input_data.get("cwd", "")).name,
                sound=SOUND_QUESTION if waiting else SOUND_DONE,
                persistent=waiting,
            )
    except Exception:
        # A notification must never disturb the session
        pass
    sys.exit(0)


if __name__ == "__main__":
    main()
