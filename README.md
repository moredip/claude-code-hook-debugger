# Claude Code Hook Debugger

A Claude Code plugin that intercepts all hook events and logs detailed information for debugging purposes.

## Installation

```bash
claude --plugin-dir /path/to/claude-code-hook-debugger
```

## Usage

Once the plugin is loaded, all hook events will be logged to `.claude-hook-debug.log` in your project directory.

To watch logs in real-time:

```bash
tail -f .claude-hook-debug.log
```

## Hook Events Captured

- **PreToolUse** - Before tool execution
- **PostToolUse** - After tool completion
- **PermissionRequest** - Permission dialogs
- **Notification** - Notifications sent
- **UserPromptSubmit** - User prompt submission
- **Stop** - Main agent finishes
- **SubagentStop** - Subagent completes
- **PreCompact** - Before context compaction
- **SessionStart** - Session initialization
- **SessionEnd** - Session termination

## Log Output

Each event logs:
- Hook event name
- Timestamp
- Session ID
- Working directory
- Permission mode
- Tool name and input (when applicable)
- Tool response (for PostToolUse)
- Full raw JSON payload

## Requirements

- `jq` for JSON parsing
