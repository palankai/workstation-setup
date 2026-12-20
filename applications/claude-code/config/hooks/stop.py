#!/usr/bin/env -S uv run --script
# /// script
# requires-python = ">=3.11"
# dependencies = []
# ///
"""Stop hook: show a desktop notification when the agent finishes.

A final message that ends with a question gets the stronger sound and stays on screen.
"""

import json
import re
import sys
from pathlib import Path

from desktop_notification import SOUND_DONE, SOUND_QUESTION, send_notification


def closing_question(message):
    """Return the last line of the message if it asks a question, else None."""
    lines = [line.strip(" *_`>#-") for line in message.splitlines() if line.strip()]
    # A "?" at the end of a sentence counts, a "?" inside a URL does not
    if lines and re.search(r"""\?["')*_`\]]*(\s|$)""", lines[-1]):
        return lines[-1]
    return None


def main():
    try:
        input_data = json.load(sys.stdin)
        question = closing_question(input_data.get("last_assistant_message") or "")
        send_notification(
            title="Claude Code",
            message=question or "Work complete",
            subtitle=Path(input_data.get("cwd", "")).name,
            sound=SOUND_QUESTION if question else SOUND_DONE,
            persistent=bool(question),
        )
    except Exception:
        # A notification must never disturb the session
        pass
    sys.exit(0)


if __name__ == "__main__":
    main()
