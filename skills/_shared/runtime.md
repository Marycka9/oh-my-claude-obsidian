# Host Runtime Mapping

These skills run under more than one agent host: **Claude Code** and **Google Antigravity** (`agy` CLI, Antigravity IDE / 2.0). Skill bodies use Claude Code vocabulary; this file maps it to the host you are actually running in. Determine the host from your own tool list, then read every skill through the matching column.

## Tools and concepts

| Skill text says | Claude Code | Antigravity |
|---|---|---|
| "spawn agents in parallel via the Agent tool" | `Agent` (Task) tool, several calls in one message | `invoke_subagent`, several calls in one turn (use the `research` type for read-only reviewers/critics, `self` when the agent must run commands). Wait for their messages instead of polling |
| "Read", "Grep", "Glob" | `Read`, `Grep`, `Glob` | `read_file`; `run_command` with `rg` / `grep` / `find` |
| "Edit", "Write" | `Edit`, `Write` | `edit_file`, `write_file` |
| "Bash" | `Bash` | `run_command` |
| "WebFetch", "WebSearch" | `WebFetch`, `WebSearch` | `search_web`; to fetch a URL, `run_command` with `curl` (needs network outside the sandbox) |
| "ask the user" / wait for confirmation | plain question | plain question, or `ask_question` for multiple choice |
| `$ARGUMENTS` | text after the slash command | the user's request text that triggered the skill (the part after the skill name, if they typed `/skill-name ...`) |
| `${CLAUDE_PLUGIN_ROOT}` | plugin root (set by Claude Code) | resolve paths relative to the `SKILL.md` you are reading (`../..` from `skills/<name>/`) |

## Locations

| What | Claude Code | Antigravity |
|---|---|---|
| Global instructions holding `vault_path` | `~/.claude/CLAUDE.md` | any of the files in [config-resolution](config-resolution.md) Step 1; `~/.claude/CLAUDE.md` is read too, so one file can serve both hosts |
| User-level skills directory (where `_skills/` from the vault get symlinked) | `~/.claude/skills/` | `~/.gemini/config/skills/` |
| Project instruction files the skills must never read for vault config or write to | `CLAUDE.md`, `CLAUDE.local.md` | `AGENTS.md`, `GEMINI.md`, `.agents/` (plus the Claude files, if present) |
| Session transcripts | `~/.claude/projects/<sanitized-cwd>/*.jsonl` | `~/.gemini/antigravity-cli/brain/<conversation-id>/.system_generated/logs/transcript.jsonl` (not yet supported by `restore-history`) |

Wherever a skill says "the code repo's CLAUDE.md", read it as "any agent instruction file in the code repo" — the zero-footprint rule applies to all of them.

## Antigravity sandbox

The vault usually lives outside the workspace, and Antigravity runs commands in a sandbox with access to the workspace only. Reading and writing vault files with `read_file` / `edit_file` / `write_file` normally works; `run_command` on vault paths (e.g. `git` in the vault, `ls`, `rg`) may need the user to approve running outside the sandbox. Ask once, explain why (vault access), and do not try to work around the sandbox. Suggest adding the vault as a second workspace if the user approves vault commands often.
