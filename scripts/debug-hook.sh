#!/bin/bash

# Claude Code Hook Debugger
# Reads hook event JSON from stdin and logs detailed information to a file

# Log file location
LOG_FILE="$CLAUDE_PROJECT_DIR/.claude-hook-debug.log"
LOCK_FILE="$CLAUDE_PROJECT_DIR/.claude-hook-debug.lock"

# Read all input from stdin
INPUT=$(cat)

# Extract common fields using jq (with fallbacks for missing fields)
HOOK_EVENT=$(echo "$INPUT" | jq -r '.hook_event_name // "unknown"')
SESSION_ID=$(echo "$INPUT" | jq -r '.session_id // "unknown"')
CWD=$(echo "$INPUT" | jq -r '.cwd // "unknown"')
PERMISSION_MODE=$(echo "$INPUT" | jq -r '.permission_mode // "unknown"')
TOOL_NAME=$(echo "$INPUT" | jq -r '.tool_name // empty')
TOOL_USE_ID=$(echo "$INPUT" | jq -r '.tool_use_id // empty')
TRANSCRIPT_PATH=$(echo "$INPUT" | jq -r '.transcript_path // empty')

# Event-specific fields
TOOL_INPUT=$(echo "$INPUT" | jq -r 'if .tool_input then (.tool_input | tostring) else empty end')
TOOL_RESPONSE=$(echo "$INPUT" | jq -r 'if .tool_response then (.tool_response | tostring) else empty end')
NOTIFICATION_TYPE=$(echo "$INPUT" | jq -r '.notification_type // empty')
PROMPT=$(echo "$INPUT" | jq -r '.prompt // empty')

# Get timestamp
TIMESTAMP=$(date '+%Y-%m-%d %H:%M:%S')

# Build output in a variable first, then write atomically with lock
OUTPUT=$(cat <<EOF

===============================================================================
  HOOK EVENT: $HOOK_EVENT
===============================================================================
  Timestamp:       $TIMESTAMP
  Session ID:      $SESSION_ID
  Working Dir:     $CWD
  Permission Mode: $PERMISSION_MODE
EOF
)

if [ -n "$TOOL_NAME" ]; then
  OUTPUT="$OUTPUT
  Tool Name:       $TOOL_NAME"
fi

if [ -n "$TOOL_USE_ID" ]; then
  OUTPUT="$OUTPUT
  Tool Use ID:     $TOOL_USE_ID"
fi

if [ -n "$TRANSCRIPT_PATH" ]; then
  OUTPUT="$OUTPUT
  Transcript:      $TRANSCRIPT_PATH"
fi

if [ -n "$NOTIFICATION_TYPE" ]; then
  OUTPUT="$OUTPUT
  Notification:    $NOTIFICATION_TYPE"
fi

if [ -n "$PROMPT" ]; then
  OUTPUT="$OUTPUT
  -------------------------------------------------------------------------------
  Prompt:
$(echo "$PROMPT" | sed 's/^/    /')"
fi

if [ -n "$TOOL_INPUT" ] && [ "$TOOL_INPUT" != "{}" ]; then
  OUTPUT="$OUTPUT
  -------------------------------------------------------------------------------
  Tool Input:
$(echo "$INPUT" | jq -r '.tool_input' 2>/dev/null | sed 's/^/    /')"
fi

if [ -n "$TOOL_RESPONSE" ]; then
  RESPONSE_LENGTH=${#TOOL_RESPONSE}
  if [ "$RESPONSE_LENGTH" -gt 1000 ]; then
    OUTPUT="$OUTPUT
  -------------------------------------------------------------------------------
  Tool Response:
$(echo "$INPUT" | jq -r '.tool_response' 2>/dev/null | head -c 1000 | sed 's/^/    /')
    ... (truncated, $RESPONSE_LENGTH chars total)"
  else
    OUTPUT="$OUTPUT
  -------------------------------------------------------------------------------
  Tool Response:
$(echo "$INPUT" | jq -r '.tool_response' 2>/dev/null | sed 's/^/    /')"
  fi
fi

OUTPUT="$OUTPUT
  -------------------------------------------------------------------------------
  Raw JSON Payload:
$(echo "$INPUT" | jq '.' 2>/dev/null | sed 's/^/    /')
===============================================================================
"

# Write atomically using mkdir (portable lock mechanism)
# mkdir is atomic on all Unix systems
while ! mkdir "$LOCK_FILE" 2>/dev/null; do
  sleep 0.01
done

# Write output
echo "$OUTPUT" >> "$LOG_FILE"

# Release lock
rmdir "$LOCK_FILE"

# Exit successfully to allow the operation to proceed
exit 0
