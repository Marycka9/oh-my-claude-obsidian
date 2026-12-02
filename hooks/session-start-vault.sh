#!/usr/bin/env bash
# SessionStart hook: if the current directory is registered in the vault master
# index, tell Claude the project's vault location so it can offer /obsidian-load.
# After a compaction (source == "compact") it instead asks Claude to save the
# session log right away, from what the compaction summary preserved.
# Silent no-op outside registered projects.
set -eu

# shellcheck source=lib/vault-project.sh
. "$(dirname "$0")/lib/vault-project.sh"

input=$(cat 2>/dev/null || true)
source=$(printf '%s' "$input" | jq -r '.source // ""' 2>/dev/null || true)

detect_vault_project || exit 0

proj=$(json_escape "$VAULT_PROJECT")
path=$(json_escape "$VAULT_PROJECT_PATH")

if [ "$source" = "compact" ]; then
  printf '{"hookSpecificOutput":{"hookEventName":"SessionStart","additionalContext":"The context of this session was just compacted. This repository is registered in the Obsidian vault as project \\"%s\\" (%s). Before doing anything else, save the session log with the obsidian-session skill (append mode), using the compaction summary as the source: work done, decisions, topics touched, open TODOs. Only what is not already in today'"'"'s session file. If the summary shows substantial discussion of a feature or a decision, mention that obsidian-topic / obsidian-decision may be worth running too. Then continue with the task."}}\n' "$proj" "$path"
  exit 0
fi

printf '{"hookSpecificOutput":{"hookEventName":"SessionStart","additionalContext":"This repository is registered in the Obsidian vault master index as project \\"%s\\" (%s). Vault notes are available: load project context with the obsidian-load skill (/obsidian-load) before starting substantive work."}}\n' "$proj" "$path"
