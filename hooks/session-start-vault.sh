#!/usr/bin/env bash
# SessionStart hook (Claude Code and Antigravity): if the agent's directory is
# registered in the vault master index, tell the agent the project's vault
# location so it can offer /obsidian-load.
# Claude Code only: after a compaction (source == "compact") it instead asks
# the agent to save the session log right away, from what the compaction
# summary preserved.
# Silent no-op outside registered projects.
set -eu

# shellcheck source=lib/vault-project.sh
. "$(dirname "$0")/lib/vault-project.sh"

read_hook_input
source=$(printf '%s' "$HOOK_INPUT" | jq -r '.source // ""' 2>/dev/null || true)

if ! detect_vault_project; then
  emit_none
  exit 0
fi

if [ "$source" = "compact" ]; then
  emit_context "The context of this session was just compacted. This repository is registered in the Obsidian vault as project \"$VAULT_PROJECT\" ($VAULT_PROJECT_PATH). Before doing anything else, save the session log with the obsidian-session skill (append mode), using the compaction summary as the source: work done, decisions, topics touched, open TODOs. Only what is not already in today's session file. If the summary shows substantial discussion of a feature or a decision, mention that obsidian-topic / obsidian-decision may be worth running too. Then continue with the task." SessionStart
  exit 0
fi

emit_context "This repository is registered in the Obsidian vault master index as project \"$VAULT_PROJECT\" ($VAULT_PROJECT_PATH). Vault notes are available: load project context with the obsidian-load skill (/obsidian-load) before starting substantive work." SessionStart
