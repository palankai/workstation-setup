---
stereotype: application
id: claude-code
name: "Claude Code"
kind: CLI Tool
description: "Claude Code, Anthropic's agentic coding CLI, with hooks, status line and settings linked"
tags: [ai, agent]
dependencies: [jq-json-processor]
homepage: https://claude.com/claude-code
legacy: components/ai/claude-code
---

# Claude Code

Claude Code, Anthropic's agentic coding CLI, with hooks, status line and settings linked.

<https://claude.com/claude-code>

## Notes

Status line script (`config/statusline-command.sh`) needs `jq`.
Settings are linked from `sensitive/targets/$WORKSTATION/dotfiles/.claude/settings.json`.
Skills in `skills/<name>/` are linked into `~/.claude/skills/<name>` on every machine; the
`agentic-apps` skill there points agents at `applications/agentic-apps/README.md`. The profile's private skills, in
`sensitive/targets/$WORKSTATION/skills/<name>/`, are linked the same way, and so are its output styles from
`sensitive/targets/$WORKSTATION/dotfiles/.claude/output-styles/` into `~/.claude/output-styles/`.

`30-generate.py` links the agent instructions (`ws generate`), so editing them in place edits the repository:

- `~/.claude/CLAUDE.md` to `instructions/user.md`: everywhere
- `~/.claude/rules/$WORKSTATION.md` to the profile's `sensitive/targets/$WORKSTATION/instructions/user.md`, when
  there is one: everywhere, as a rules file
- `~/Workstation/CLAUDE.md` to `instructions/workstation.md`: sessions started in `~/Workstation`
- `~/Workstation/CLAUDE.local.md` to the profile's `sensitive/targets/$WORKSTATION/instructions/workstation.md`,
  when there is one

The sources aren't called CLAUDE.md or AGENTS.md so agents working in this folder don't take them as instructions
for it.
