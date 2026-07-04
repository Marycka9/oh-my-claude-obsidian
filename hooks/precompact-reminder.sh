#!/usr/bin/env bash
# PreCompact hook: backstop reminder before context compaction — details are
# about to be summarized away, so surface a save prompt to the user.
set -eu

cat <<'EOF'
{"systemMessage":"Context is about to be compacted. If this session has unsaved progress, consider /obsidian-session (and /obsidian-topic for deep discussions) so details survive."}
EOF
