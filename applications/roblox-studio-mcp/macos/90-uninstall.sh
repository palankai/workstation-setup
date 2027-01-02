claude="$(command -v claude || echo "$HOME/.local/bin/claude")"
if [ -f "$HOME/.claude.json" ] && jq -e '.mcpServers.Roblox_Studio' "$HOME/.claude.json" >/dev/null; then
    "$claude" mcp remove --scope user Roblox_Studio
fi
