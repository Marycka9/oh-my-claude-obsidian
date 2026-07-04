#!/usr/bin/env bash
# PostToolUse(Bash) hook: after a `git commit`, nudge Claude to update the
# vault session log / topics if meaningful progress accumulated.
# Throttled to once per 30 minutes per session to avoid noise.
set -eu

input=$(cat)

cmd=$(printf '%s' "$input" | jq -r '.tool_input.command // ""' 2>/dev/null) || exit 0
case "$cmd" in
  *"git commit"*) ;;
  *) exit 0 ;;
esac

session_id=$(printf '%s' "$input" | jq -r '.session_id // "unknown"' 2>/dev/null) || session_id="unknown"
stamp="${TMPDIR:-/tmp}/obsidian-commit-nudge-${session_id}"
now=$(date +%s)
if [ -f "$stamp" ]; then
  last=$(cat "$stamp" 2>/dev/null || echo 0)
  [ $((now - last)) -lt 1800 ] && exit 0
fi
echo "$now" > "$stamp"

cat <<'EOF'
{"hookSpecificOutput":{"hookEventName":"PostToolUse","additionalContext":"A git commit was just made. If meaningful progress has accumulated since the last vault session save, briefly update the session log (obsidian-session skill, append mode) and any affected topics — only what is new. Skip silently if the last save is recent or the commit was trivial (fixup, typo, formatting)."}}
EOF
