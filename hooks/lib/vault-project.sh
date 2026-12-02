#!/usr/bin/env bash
# Shared helper, sourced by hooks: detect whether the current directory belongs
# to a project registered in the vault master index (_Claude_Projects.md, Repo
# column). On success sets VAULT_PROJECT and VAULT_PROJECT_PATH and returns 0;
# returns 1 otherwise.

detect_vault_project() {
  local claude_md="$HOME/.claude/CLAUDE.md"
  [ -f "$claude_md" ] || return 1

  local vault_path
  vault_path=$(sed -n 's/^- *vault_path: *//p' "$claude_md" | head -1)
  [ -n "$vault_path" ] || return 1

  local registry="$vault_path/_Claude_Projects.md"
  [ -f "$registry" ] || return 1

  # Table columns: | Project | Path | Repo | Language | Initialized | Last touched |
  # Repo may hold several paths separated by ';'. Match when a repo path is a
  # prefix of the current working directory.
  local match
  match=$(awk -F'|' -v cwd="$(pwd)" '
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
