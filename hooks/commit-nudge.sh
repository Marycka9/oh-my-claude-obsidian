#!/usr/bin/env bash
# After a `git commit`, nudge the agent to update the vault session log /
# topics if meaningful progress accumulated. Throttled to once per 30 minutes
# per session to avoid noise.
#
# Claude Code: PostToolUse(Bash) — the nudge goes out directly as
#   additionalContext.
# Antigravity: PostToolUse cannot add context (only replace the tool result),
#   so it runs twice: PostToolUse(run_command) marks a pending nudge, and
#   PreInvocation delivers it before the next model call.
set -eu

# shellcheck source=lib/vault-project.sh
. "$(dirname "$0")/lib/vault-project.sh"

read_hook_input
command -v jq >/dev/null 2>&1 || { emit_none; exit 0; }

msg="A git commit was just made. If meaningful progress has accumulated since the last vault session save, briefly update the session log (obsidian-session skill, append mode) and any affected topics — only what is new. Skip silently if the last save is recent or the commit was trivial (fixup, typo, formatting)."

tmp="${TMPDIR:-/tmp}"
stamp="$tmp/obsidian-commit-nudge-${HOOK_SESSION}"
pending="$tmp/obsidian-commit-nudge-pending-${HOOK_SESSION}"

# Antigravity, before a model call: deliver a pending nudge, if any.
if [ "$HOOK_EVENT" = "PreInvocation" ]; then
  if [ -f "$pending" ]; then
    rm -f "$pending"
    emit_context "$msg"
  else
    emit_none
  fi
  exit 0
fi

cmd=$(printf '%s' "$HOOK_INPUT" | jq -r '.tool_input.command // .toolCall.args.CommandLine // ""' 2>/dev/null) || cmd=""
case "$cmd" in
  *"git commit"*) ;;
  *) emit_none; exit 0 ;;
esac

now=$(date +%s)
if [ -f "$stamp" ]; then
  last=$(cat "$stamp" 2>/dev/null || echo 0)
  if [ $((now - last)) -lt 1800 ]; then
    emit_none
    exit 0
  fi
fi
echo "$now" > "$stamp"

if [ "$HOOK_HOST" = "antigravity" ]; then
  : > "$pending"
  emit_none
else
  emit_context "$msg" PostToolUse
fi
