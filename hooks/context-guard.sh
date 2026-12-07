#!/usr/bin/env bash
# Warn the agent when the context is close to auto-compaction, so it saves the
# session to the vault while it still has the full details.
#   Claude Code: UserPromptSubmit / PostToolUse.
#   Antigravity: PreInvocation (before every model call).
# Hooks get no context-usage fields, so usage is read from the transcript:
#   Claude Code: the last main-thread assistant message's usage (input +
#     cache_creation + cache_read tokens), the same sum the status line uses;
#   Antigravity: the last model step's input_tokens + cache_read_tokens.
#
# The compaction point is an estimate:
#   window  = OBSIDIAN_COMPACT_WINDOW, else (Claude Code only)
#             CLAUDE_CODE_AUTO_COMPACT_WINDOW, else a numeric autoCompactWindow
#             from settings; default 400000 (Claude Code) / 200000 (Antigravity)
#   compact = window * 0.92 (Claude Code compacts at ~367K on a 400K window),
#             scaled by CLAUDE_AUTOCOMPACT_PCT_OVERRIDE when set
#   warn at   compact * (100 - OBSIDIAN_COMPACT_WARN_LEFT_PCT) / 100, default 10
# Fires once per approach; re-arms after usage drops (i.e. after a compaction).
# Silent no-op outside registered projects.
set -eu

# shellcheck source=lib/vault-project.sh
. "$(dirname "$0")/lib/vault-project.sh"

read_hook_input
command -v jq >/dev/null 2>&1 || { emit_none; exit 0; }

transcript="$HOOK_TRANSCRIPT"
session_id="$HOOK_SESSION"
if [ -z "$transcript" ] || [ ! -f "$transcript" ] || ! detect_vault_project; then
  emit_none
  exit 0
fi

# "200k" / "1m" / "350000" -> integer tokens; empty on anything else.
to_tokens() {
  printf '%s' "$1" | tr 'A-Z' 'a-z' | awk '
    /^[0-9]+$/   { print $0; exit }
    /^[0-9]+k$/  { sub(/k$/, ""); print $0 * 1000; exit }
    /^[0-9]+m$/  { sub(/m$/, ""); print $0 * 1000000; exit }'
}

window=$(to_tokens "${OBSIDIAN_COMPACT_WINDOW:-}")
if [ -z "$window" ] && [ "$HOOK_HOST" = "antigravity" ]; then
  window=200000
fi
[ -n "$window" ] || window=$(to_tokens "${CLAUDE_CODE_AUTO_COMPACT_WINDOW:-}")
if [ -z "$window" ]; then
  for f in "$HOOK_CWD/.claude/settings.local.json" "$HOOK_CWD/.claude/settings.json" "$HOME/.claude/settings.json"; do
    [ -f "$f" ] || continue
    v=$(jq -r '.autoCompactWindow // empty' "$f" 2>/dev/null || true)
    window=$(to_tokens "$v")
    [ -n "$window" ] && break
  done
fi
[ -n "$window" ] || window=400000

compact=$((window * 92 / 100))
pct="${CLAUDE_AUTOCOMPACT_PCT_OVERRIDE:-}"
case "$pct" in
  ''|*[!0-9]*) ;;
  *) [ "$pct" -ge 1 ] && [ "$pct" -le 100 ] && compact=$((window * pct / 100)) ;;
esac

left="${OBSIDIAN_COMPACT_WARN_LEFT_PCT:-10}"
case "$left" in ''|*[!0-9]*) left=10 ;; esac
threshold=$((compact * (100 - left) / 100))

# Last main-thread usage; tolerate a partially written final line.
if [ "$HOOK_HOST" = "antigravity" ]; then
  used=$(tail -n 400 "$transcript" | jq -R -r '
    fromjson? | select(.input_tokens != null)
    | ((.input_tokens // 0) + (.cache_read_tokens // 0))' \
    2>/dev/null | tail -1)
else
  used=$(tail -n 400 "$transcript" | jq -R -r '
    fromjson? | select(.type == "assistant" and (.isSidechain | not) and .message.usage != null)
    | .message.usage
    | ((.input_tokens // 0) + (.cache_creation_input_tokens // 0) + (.cache_read_input_tokens // 0))' \
    2>/dev/null | tail -1)
fi
case "$used" in ''|*[!0-9]*) emit_none; exit 0 ;; esac

stamp="${TMPDIR:-/tmp}/obsidian-context-guard-${session_id}"
if [ "$used" -lt "$threshold" ]; then
  rm -f "$stamp"
  emit_none
  exit 0
fi
if [ -f "$stamp" ]; then
  emit_none
  exit 0
fi
date +%s > "$stamp"

remaining=$((compact - used))
[ "$remaining" -lt 0 ] && remaining=0
msg="Context is close to auto-compaction: about ${used} tokens used, roughly ${remaining} left before it compacts (estimate). Details of this session will soon be summarized away. Before continuing with anything large, save to the Obsidian vault now: run the obsidian-session skill (append mode) with what was done, decisions, and open TODOs; if a feature or a decision was discussed in depth and not saved yet, run obsidian-topic or obsidian-decision for it. Keep it brief, then carry on with the task."

emit_context "$msg"
