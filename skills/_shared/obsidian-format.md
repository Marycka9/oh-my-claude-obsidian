# Obsidian Formatting Canon

All vault writes follow these rules. Based on Obsidian Flavored Markdown conventions.

## Links

- `[[wikilinks]]` for every in-vault reference (rename-tracked by Obsidian). `[text](url)` only for external URLs.
- Variants: `[[Note#Heading]]` (section), `[[Note#^block-id]]` (block; put `^block-id` at the end of the target paragraph), `[[Note|Display text]]`.
- Links inside frontmatter must be quoted: `related: "[[Other Note]]"`.

## Frontmatter

- Field names in English, always: `type`, `status`, `created`, `updated`, `tags`, `related`, `sessions`, `decisions`, `topics`, `project`.
- Dates as `YYYY-MM-DD` (datetime `YYYY-MM-DD HH:MM` only in `hot.md`).
- `tags`: lowercase ASCII, hyphens allowed, no spaces. Base tag is set by the writing skill (`session`, `topic`, `decision`, ...); layer tags (`frontend`, `backend`, `infra`, `data`) and domain tags are added per content.
- Special Obsidian properties when useful: `aliases`, `cssclasses`.

## Body

- Pipe tables only — never Unicode box-drawing.
- Plain Markdown — no inline HTML.
- ASCII arrows (`->`, `<-`, `=>`), never Unicode arrows.
- Checkboxes `- [ ]` / `- [x]`.
- Spaces (not tabs) for nested list indentation.
- Callouts for highlights: `> [!note]`, `> [!warning]`, foldable with `-`/`+` after the type: `> [!note]- Folded by default`.
- `%%hidden comment%%` for agent-only metadata that should not render.

## Diagrams

- Mermaid in fenced ```mermaid blocks — Obsidian renders natively. C4 via `C4Context`/`C4Container` blocks; sequence via `sequenceDiagram`.
- Make Mermaid nodes clickable wikilinks where relevant: `class NodeName internal-link;`.
- Never dump a large Mermaid diagram into chat output: write it to the vault file first, then confirm in prose what it shows (with the file path).
- Validate that Mermaid parses before finishing: balanced quotes, no stray `<`/`>` in labels, declared participants.

## Language

- Note content is written in the project's `language` (from config resolution), independent of the chat language.
- Structure never localizes: frontmatter keys, `type` values, file naming patterns, and machine-readable tokens stay English even when body text is Russian.
