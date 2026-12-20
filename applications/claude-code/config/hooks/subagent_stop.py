#!/usr/bin/env -S uv run --script
# /// script
# requires-python = ">=3.11"
# dependencies = []
# ///
"""SubagentStop hook: show a silent desktop notification when a subagent finishes."""

import json
import sys
from pathlib import Path

from desktop_notification import send_notification


def main():
    try:
        input_data = json.load(sys.stdin)
        agent_type = input_data.get("agent_type") or "Subagent"
        send_notification(
            title="Claude Code",
            message=f"{agent_type} finished",
            subtitle=Path(input_data.get("cwd", "")).name,
            sound=None,
        )
    except Exception:
        # A notification must never disturb the session
        pass
    sys.exit(0)


if __name__ == "__main__":
    main()
