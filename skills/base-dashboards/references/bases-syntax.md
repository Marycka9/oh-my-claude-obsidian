# Obsidian Bases — syntax subset for dashboards

A `.base` file is YAML rendered by Obsidian as database views over notes. This is the subset the dashboards need; full canon: help.obsidian.md/bases/syntax.

## File skeleton

```yaml
filters:            # global — applies to ALL views
  and:
    - 'type == "topic"'
    - 'file.inFolder("1. Work/Project/topics")'

formulas:           # computed properties, referenced as formula.<name>
  status_icon: 'if(status == "active", "🔥", "✅")'

properties:         # display config per property
  formula.status_icon:
    displayName: ""
  updated:
    displayName: "Updated"

views:
  - type: table     # table | cards | list
    name: "View Name"
    limit: 30
    filters:        # view-specific, same shape as global
      and:
        - 'status != "archived"'
    groupBy:
      property: status
      direction: ASC
    sort:
      - property: updated
        direction: DESC
    order:          # columns, in order
      - file.name
      - status
      - formula.status_icon
```

## Filters

- A filter is a quoted expression string, or an object with exactly ONE key: `and`, `or`, `not` (each a list, nestable).
- Operators: `==`, `!=`, `>`, `<`, `>=`, `<=`, `&&`, `||`, `!`.
- Frontmatter properties are referenced bare (`status`, `type`) or as `note.status`.
- Useful file functions: `file.hasTag("x")`, `file.inFolder("path")` (includes subfolders), `file.hasProperty("x")`, `file.hasLink(other)`.

## Properties available

| Property | Meaning |
|---|---|
| `file.name` / `file.basename` | file name (with/without extension) |
| `file.folder`, `file.path` | location |
| `file.ctime`, `file.mtime` | created/modified timestamps (Date) |
| `file.tags`, `file.links`, `file.backlinks` | lists |
| any frontmatter key | note property (`status`, `type`, `created`, `updated`, ...) |

## Formulas

- Globals: `if(cond, then, else?)`, `date(str)`, `now()`, `today()`, `link(path, display?)`, `min()`, `max()`, `number()`, `icon(lucide-name)`.
- Strings: `.contains()`, `.startsWith()`, `.isEmpty()`, `.lower()`, `.slice()`, `.split()`; numbers: `.round(d)`, `.floor()`, `.toFixed(p)`; lists: `.length`, `.contains()`, `.join()`, `.unique()`; dates: `.format("YYYY-MM-DD")` (Moment pattern), `.relative()`, fields `.year`/`.month`/`.day`.
- **Duration gotcha**: subtracting dates yields a Duration, not a number. Access a numeric field first, then round: `(now() - file.mtime).days.round(0)` — never `(now() - file.mtime).round(0)`.
- **Null guard**: properties may be missing on some notes — `if(due, (date(due) - today()).days, "")`.
- Nested `if()` is the idiom for status icons: `if(s == "a", "X", if(s == "b", "Y", "Z"))`.

## Quoting rules (the usual breakage)

- A formula containing double quotes is wrapped in single quotes: `'if(done, "Yes", "No")'`.
- Plain strings with `:` or other YAML-special chars must be quoted: `displayName: "Status: Active"`.
- Folder paths with spaces work fine inside the expression's double quotes: `'file.inFolder("1. Work/My Project/topics")'`.

## Validation checklist (run before finishing)

1. File parses as YAML (`python3 -c "import yaml,sys; yaml.safe_load(open(sys.argv[1]))" x.base`).
2. Every `formula.X` used in `order`/`properties`/`sort` is defined under `formulas` (fails silently otherwise).
3. Every filter object has exactly one of `and`/`or`/`not`.
4. No Duration `.round()` without a numeric field; every possibly-missing property is `if()`-guarded.
5. Quoting per the rules above; single/double quotes balanced inside every expression.

## Embedding in Markdown

```markdown
![[dashboards/decisions.base]]
![[dashboards/decisions.base#View Name]]
```
