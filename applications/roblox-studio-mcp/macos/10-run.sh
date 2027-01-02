# Register Studio's own MCP server with Claude Code, for every project
server="/Applications/RobloxStudio.app/Contents/MacOS/StudioMCP"
claude="$(command -v claude || echo "$HOME/.local/bin/claude")"
if [ ! -x "$server" ]; then
    echo "$server not found; is Roblox Studio installed and up to date?" >&2
    exit 1
fi
registered=""
if [ -f "$HOME/.claude.json" ]; then
    registered="$(jq -r '.mcpServers.Roblox_Studio.command // empty' "$HOME/.claude.json")"
fi
if [ -z "$registered" ]; then
    "$claude" mcp add --scope user Roblox_Studio -- "$server"
elif [ "$registered" != "$server" ]; then
    echo "Roblox_Studio is already registered with another command, left as it is: $registered" >&2
fi
