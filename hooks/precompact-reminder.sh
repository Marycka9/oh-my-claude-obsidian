#!/usr/bin/env bash
# PreCompact hook. Hooks cannot run a skill themselves, and PreCompact does not
# support prompt/agent hooks, so saving happens in two steps:
#   1. here: stdout of a PreCompact hook becomes instructions for the
#      compaction summary, so we tell the summarizer to keep everything the
#      session log needs (systemMessage would be discarded for this event);
#   2. SessionStart(source=compact), in session-start-vault.sh: Claude is told
#      to run obsidian-session from that summary right after compaction.
# Silent no-op outside registered projects.
set -eu

# shellcheck source=lib/vault-project.sh
. "$(dirname "$0")/lib/vault-project.sh"

cat >/dev/null 2>&1 || true

detect_vault_project || exit 0

cat <<'EOF_INSTR'
This session belongs to a project tracked in an Obsidian vault. Right after this compaction the session log will be written from your summary, so the summary must keep, concretely and without vague wording:
- what was done: features, fixes, files and modules changed, commits made (hashes or messages);
- decisions taken and the alternatives rejected, with the reasons;
- names of vault topics, ADRs or notes that were read, created or discussed;
- open questions, blockers and TODOs left for later;
- whether obsidian-session / obsidian-topic / obsidian-decision were already run in this session, and when.
EOF_INSTR
