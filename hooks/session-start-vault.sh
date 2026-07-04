#!/usr/bin/env bash
# SessionStart hook: if the current directory is registered in the vault master
# index (_Claude_Projects.md, Repo column), tell Claude the project's vault
# location so it can offer /obsidian-load. Silent no-op otherwise.
set -eu

claude_md="$HOME/.claude/CLAUDE.md"
[ -f "$claude_md" ] || exit 0

vault_path=$(sed -n 's/^- *vault_path: *//p' "$claude_md" | head -1)
[ -n "$vault_path" ] || exit 0

registry="$vault_path/_Claude_Projects.md"
[ -f "$registry" ] || exit 0

cwd=$(pwd)

# Table columns: | Project | Path | Repo | Language | Initialized | Last touched |
# Repo may hold several paths separated by ';'. Match when a repo path is a
# prefix of the current working directory.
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

[ -n "$match" ] || exit 0

proj=$(printf '%s' "$match" | cut -f1)
path=$(printf '%s' "$match" | cut -f2 | sed 's/"/\\"/g')
proj=$(printf '%s' "$proj" | sed 's/"/\\"/g')

printf '{"hookSpecificOutput":{"hookEventName":"SessionStart","additionalContext":"This repository is registered in the Obsidian vault master index as project \\"%s\\" (%s). Vault notes are available: load project context with the obsidian-load skill (/obsidian-load) before starting substantive work."}}\n' "$proj" "$path"
