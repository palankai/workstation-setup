"""Agent instructions: links to the shared part here and to the profile's own part in the private repository,
so an edit in place is an edit to the repository.

The Workstation parts are two links: Claude Code loads CLAUDE.local.md after CLAUDE.md. (An `@` import of
the shared part didn't load: it's outside ~/Workstation.) The profile's user-level part is a rules file, which
Claude Code loads for every project next to ~/.claude/CLAUDE.md.
"""

from workstation_manager.generator import app_file, link, profile, profile_file

link("~/.claude/CLAUDE.md", app_file("instructions/user.md"))
link(f"~/.claude/rules/{profile()}.md", profile_file("instructions/user.md", optional=True))
link("~/Workstation/CLAUDE.md", app_file("instructions/workstation.md"))
link("~/Workstation/CLAUDE.local.md", profile_file("instructions/workstation.md", optional=True))
