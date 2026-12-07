#!/usr/bin/env bash
# Shared helper, sourced by hooks. Works under both hosts:
#   - Claude Code: snake_case payload (hook_event_name, session_id, ...),
#     output via hookSpecificOutput.additionalContext.
#   - Antigravity: camelCase payload (hookEventName, conversationId, cwd, ...),
#     output via injectSteps[].systemMessage. Hooks run in the plugin
#     directory, so the agent's directory comes from the payload's `cwd`.

# Read the hook payload from stdin once and derive host-neutral fields:
#   HOOK_INPUT, HOOK_HOST (claude|antigravity), HOOK_EVENT, HOOK_SESSION,
#   HOOK_TRANSCRIPT, HOOK_CWD.
read_hook_input() {
  HOOK_INPUT=$(cat 2>/dev/null || true)
  HOOK_HOST=claude
  HOOK_EVENT=""
  HOOK_SESSION="unknown"
  HOOK_TRANSCRIPT=""
  HOOK_CWD=$(pwd)
  command -v jq >/dev/null 2>&1 || return 0
  [ -n "$HOOK_INPUT" ] || return 0

  local fields
  fields=$(printf '%s' "$HOOK_INPUT" | jq -r '
    [ (if has("hookEventName") or has("conversationId") then "antigravity" else "claude" end),
      (.hookEventName // .hook_event_name // ""),
      (.conversationId // .session_id // "unknown"),
      (.transcriptPath // .transcript_path // ""),
      (.cwd // (.workspacePaths // [])[0] // "")
    ] | map(tostring | gsub("[\u001f\n]"; " ")) | join("\u001f")' 2>/dev/null) || return 0
  [ -n "$fields" ] || return 0

  local cwd
  # Unit separator, not a tab: tabs are IFS whitespace and would collapse
  # empty fields.
  IFS=$'\x1f' read -r HOOK_HOST HOOK_EVENT HOOK_SESSION HOOK_TRANSCRIPT cwd <<EOF
$fields
EOF
  [ -n "$cwd" ] && HOOK_CWD="$cwd"
  return 0
}

# vault_path resolution (first hit wins):
#   1. $OBSIDIAN_VAULT_PATH
#   2. `- vault_path: ...` line in a global agent instructions file:
#      ~/.claude/CLAUDE.md, ~/.gemini/GEMINI.md, ~/.gemini/AGENTS.md,
#      ~/.gemini/config/GEMINI.md, ~/.gemini/config/AGENTS.md
resolve_vault_path() {
  if [ -n "${OBSIDIAN_VAULT_PATH:-}" ]; then
    printf '%s' "$OBSIDIAN_VAULT_PATH"
    return 0
  fi
  local f v
  for f in "$HOME/.claude/CLAUDE.md" "$HOME/.gemini/GEMINI.md" "$HOME/.gemini/AGENTS.md" \
           "$HOME/.gemini/config/GEMINI.md" "$HOME/.gemini/config/AGENTS.md"; do
    [ -f "$f" ] || continue
    v=$(sed -n 's/^- *vault_path: *//p' "$f" | head -1)
    if [ -n "$v" ]; then
      printf '%s' "$v"
      return 0
    fi
  done
  return 1
}

# Detect whether the agent's directory belongs to a project registered in the
# vault master index (_Claude_Projects.md, Repo column). On success sets
# VAULT_PROJECT and VAULT_PROJECT_PATH and returns 0; returns 1 otherwise.
# Optional $1: directory to check (default: HOOK_CWD, else pwd).
detect_vault_project() {
  local cwd="${1:-${HOOK_CWD:-$(pwd)}}"

  local vault_path
  vault_path=$(resolve_vault_path) || return 1
  [ -n "$vault_path" ] || return 1

  local registry="$vault_path/_Claude_Projects.md"
  [ -f "$registry" ] || return 1

  # Table columns: | Project | Path | Repo | Language | Initialized | Last touched |
  # Repo may hold several paths separated by ';'. Match when a repo path is a
  # prefix of the agent's working directory.
  local match
  match=$(awk -F'|' -v cwd="$cwd" '
    NF >= 5 {
      proj = $2; path = $3; repo = $4
      gsub(/^[ \t]+|[ \t]+$/, "", proj)
      gsub(/^[ \t]+|[ \t]+$/, "", path)
      gsub(/^[ \t]+|[ \t]+$/, "", repo)
      if (repo == "" || repo == "Repo" || repo ~ /^-+$/) next
      n = split(repo, arr, ";")
      for (i = 1; i <= n; i++) {
        r = arr[i]
        gsub(/^[ \t]+|[ \t]+$/, "", r)
        if (r != "" && index(cwd, r) == 1) { print proj "\t" path; exit }
      }
    }' "$registry")

  [ -n "$match" ] || return 1

  VAULT_PROJECT=$(printf '%s' "$match" | cut -f1)
  VAULT_PROJECT_PATH=$(printf '%s' "$match" | cut -f2)
  return 0
}

# Escape a string for embedding inside a JSON string literal.
json_escape() {
  printf '%s' "$1" | sed -e 's/\\/\\\\/g' -e 's/"/\\"/g'
}

# Print extra context for the model in the current host's format.
#   $1 = message (plain text)
#   $2 = event name for Claude Code's hookSpecificOutput (default: HOOK_EVENT)
emit_context() {
  local msg="$1" event="${2:-$HOOK_EVENT}"
  local m
  m=$(json_escape "$msg")
  if [ "$HOOK_HOST" = "antigravity" ]; then
    printf '{"injectSteps":[{"systemMessage":{"systemMessage":"%s"}}]}\n' "$m"
  else
    printf '{"hookSpecificOutput":{"hookEventName":"%s","additionalContext":"%s"}}\n' \
      "$(json_escape "$event")" "$m"
  fi
}

# Print the "nothing to do" result: Antigravity expects a JSON object on
# stdout, Claude Code expects no output.
emit_none() {
  if [ "$HOOK_HOST" = "antigravity" ]; then
    printf '{}\n'
  fi
  return 0
}
