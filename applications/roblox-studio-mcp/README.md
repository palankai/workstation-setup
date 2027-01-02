---
stereotype: application
id: roblox-studio-mcp
name: "Roblox Studio MCP"
kind: MCP Server
description: "Roblox Studio's built-in MCP server, connected to Claude Code"
tags: [ai, agent, games]
dependencies: [roblox-studio, claude-code, jq-json-processor]
homepage: https://create.roblox.com/docs/studio/mcp
---

# Roblox Studio MCP

Roblox Studio's built-in MCP server, connected to Claude Code for every project (user scope, `Roblox_Studio`).
The server is part of Roblox Studio; this only registers it.

<https://create.roblox.com/docs/studio/mcp>

## Notes

Once per machine, switch it on in Studio: Assistant > … > Manage MCP Servers > Enable Studio as MCP server.
Studio must be running for the tools to work.

Claude Code can then read and change any place you can open in Studio, not only the open one.
