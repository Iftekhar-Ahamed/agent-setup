#!/bin/bash
# PreToolUse hook for the Artifact tool: ask the user before anything is uploaded to claude.ai.
# Other actions (quickstart, list, read, open...) pass through untouched.
action=$(jq -r '.tool_input.action // "publish"')   # the tool treats a missing action as publish
[ "$action" = "publish" ] || exit 0
jq -n '{hookSpecificOutput: {hookEventName: "PreToolUse", permissionDecision: "ask",
  permissionDecisionReason: "Uploads to claude.ai. Approve only if you asked to share."}}'
