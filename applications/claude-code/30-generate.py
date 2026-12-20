"""Agent instructions: the shared part here, then the profile's own part from the private repository.

On `personal` the files are links instead, so an edit in place is an edit to the repository. The
Workstation parts are two links there: Claude Code loads CLAUDE.local.md after CLAUDE.md. (An `@` import of
the shared part didn't load: it's outside ~/Workstation.)
"""

from workstation_manager.generator import app_file, combine, link, profile, profile_file

if profile() == "personal":
    link("~/.claude/CLAUDE.md", app_file("instructions/user.md"))
    link("~/Workstation/CLAUDE.md", app_file("instructions/workstation.md"))
    link("~/Workstation/CLAUDE.local.md", profile_file("instructions/workstation.md"))
else:
    # Everywhere
    combine(
        "~/.claude/CLAUDE.md",
        app_file("instructions/user.md"),
        profile_file("instructions/user.md", optional=True),
    )
    # Sessions started in ~/Workstation
    combine(
        "~/Workstation/CLAUDE.md",
        app_file("instructions/workstation.md"),
        profile_file("instructions/workstation.md", optional=True),
    )
