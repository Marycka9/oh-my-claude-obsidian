#!/usr/bin/env node
/**
 * preextract.mjs — mechanical pre-extraction of Claude Code session transcripts.
 *
 * Parses ~/.claude/projects/<sanitized-cwd>/*.jsonl into a compact catalog JSON
 * with zero LLM involvement. The restore-history skill reads the catalog in
 * batches instead of ever reading raw JSONL wholesale.
 *
 * Usage:
 *   node preextract.mjs <repo-path> [options]
 *   node preextract.mjs --project-dir <name-under-~/.claude/projects> [options]
 *
 * Options:
 *   --out <file>       write catalog JSON to file (default: stdout)
 *   --from <date>      only sessions on/after YYYY-MM-DD
 *   --to <date>        only sessions on/before YYYY-MM-DD
 *   --recent <N>       only the N most recent sessions
 *   --min-bytes <N>    skip transcript files smaller than N bytes (default 1024)
 *
 * Node stdlib only. Prints a one-line summary to stderr, catalog JSON to
 * stdout (or --out).
 */

import { createReadStream } from "node:fs";
import { readdir, stat, writeFile } from "node:fs/promises";
import * as readline from "node:readline";
import { basename, join, resolve } from "node:path";
import { homedir } from "node:os";

const FILE_WRITE_TOOLS = new Set(["Write", "Edit", "MultiEdit", "NotebookEdit"]);
// A git mutation subcommand directly following a `git` invocation (not the word
// "commit" appearing anywhere in a compound command).
const COMMIT_RE = /(?:^|&&|\|\||;|\|)\s*git\s+(?:-C\s+\S+\s+)?(commit|push|merge|tag|rebase|cherry-pick|revert)\b/;
const FIRST_MSG_MAX = 300;
const LAST_MSG_MAX = 200;
const CMD_MAX = 200;
const MAX_COMMANDS = 20;
const MAX_FILES = 40;

// ---------------------------------------------------------------------------

function parseArgs(argv) {
  const args = { repoPath: "", projectDir: "", out: "", from: "", to: "", recent: 0, minBytes: 1024 };
  for (let i = 0; i < argv.length; i++) {
    const a = argv[i];
    if (a === "--project-dir") args.projectDir = argv[++i] || "";
    else if (a === "--out") args.out = argv[++i] || "";
    else if (a === "--from") args.from = argv[++i] || "";
    else if (a === "--to") args.to = argv[++i] || "";
    else if (a === "--recent") args.recent = parseInt(argv[++i] || "0", 10) || 0;
    else if (a === "--min-bytes") args.minBytes = parseInt(argv[++i] || "1024", 10) || 1024;
    else if (a.startsWith("--")) throw new Error(`unknown option: ${a}`);
    else if (!args.repoPath) args.repoPath = a;
    else throw new Error(`unexpected argument: ${a}`);
  }
  return args;
}

/** Claude Code sanitizes the cwd by replacing every non-alphanumeric char with "-". */
function sanitizeCwd(p) {
  return p.replace(/[^a-zA-Z0-9]/g, "-");
}

function localDate(d) {
  return `${d.getFullYear()}-${String(d.getMonth() + 1).padStart(2, "0")}-${String(d.getDate()).padStart(2, "0")}`;
}
function localTime(d) {
  return `${String(d.getHours()).padStart(2, "0")}:${String(d.getMinutes()).padStart(2, "0")}`;
}

function textFromContent(content) {
  if (typeof content === "string") return content;
  if (!Array.isArray(content)) return "";
  const parts = [];
  for (const p of content) {
    if (typeof p === "string") parts.push(p);
    else if (p && p.type === "text" && p.text) parts.push(p.text);
  }
  return parts.join(" ").trim();
}

/** A "real" user prompt — not a slash-command wrapper, hook output, or tool result. */
function isRealUserText(text) {
  if (!text) return false;
  const t = text.trim();
  if (t.length < 3) return false;
  if (t.startsWith("<command-") || t.startsWith("<local-command")) return false;
  if (t.startsWith("<system-reminder>") || t.startsWith("[Request interrupted")) return false;
  return true;
}

function squash(text, max) {
  return text.replace(/\s+/g, " ").trim().slice(0, max);
}

// ---------------------------------------------------------------------------

async function extractSession(filePath, fileStat) {
  const sessionId = basename(filePath).replace(/\.jsonl$/, "");
  const s = {
    id: sessionId,
    file: filePath,
    cwd: "",
    gitBranch: "",
    date: "",
    startTime: "",
    endTime: "",
    title: "",
    firstUserMessage: "",
    lastUserMessage: "",
    userMessageCount: 0,
    assistantTurnCount: 0,
    toolsUsed: [],
    filesTouched: [],
    commitCommands: [],
    sizeBytes: fileStat.size,
    isEmpty: true,
  };

  const tools = new Set();
  const files = new Set();
  const commits = [];
  let firstTs = "";
  let lastTs = "";

  const rl = readline.createInterface({
    input: createReadStream(filePath, { encoding: "utf8" }),
    crlfDelay: Infinity,
  });

  for await (const line of rl) {
    if (!line.trim()) continue;
    let obj;
    try {
      obj = JSON.parse(line);
    } catch {
      continue;
    }
    if (obj.isSidechain === true) continue; // subagent traffic
    if (obj.isMeta === true) continue; // injected content (skill bodies, hook output) — not the user's words

    if (!s.cwd && obj.cwd) s.cwd = String(obj.cwd);
    if (!s.gitBranch && obj.gitBranch) s.gitBranch = String(obj.gitBranch);

    const type = obj.type || "";

    if (type === "ai-title" && obj.aiTitle) s.title = String(obj.aiTitle);
    if (type === "summary" && obj.summary && !s.title) s.title = String(obj.summary);

    if (type === "user") {
      const text = textFromContent(obj.message && obj.message.content);
      if (isRealUserText(text)) {
        s.userMessageCount += 1;
        if (!s.firstUserMessage) {
          s.firstUserMessage = squash(text, FIRST_MSG_MAX);
          if (obj.timestamp) firstTs = obj.timestamp;
        }
        s.lastUserMessage = squash(text, LAST_MSG_MAX);
      }
      if (obj.timestamp) lastTs = obj.timestamp;
    }

    if (type === "assistant") {
      s.assistantTurnCount += 1;
      if (obj.timestamp) lastTs = obj.timestamp;
      if (!firstTs && obj.timestamp) firstTs = obj.timestamp;
      const content = obj.message && obj.message.content;
      if (Array.isArray(content)) {
        for (const block of content) {
          if (!block || block.type !== "tool_use") continue;
          const name = block.name || "";
          if (name) tools.add(name);
          const input = block.input || {};
          if (FILE_WRITE_TOOLS.has(name)) {
            const fp = input.file_path || input.notebook_path || "";
            if (fp && files.size < MAX_FILES) files.add(fp);
          }
          if (name === "Bash" && typeof input.command === "string" && COMMIT_RE.test(input.command)) {
            if (commits.length < MAX_COMMANDS) commits.push(squash(input.command, CMD_MAX));
          }
        }
      }
    }
  }

  if (firstTs) {
    const d = new Date(firstTs);
    if (!isNaN(d.getTime())) {
      s.date = localDate(d);
      s.startTime = localTime(d);
    }
  }
  if (!s.date) {
    s.date = localDate(fileStat.mtime);
    s.startTime = localTime(fileStat.mtime);
  }
  if (lastTs) {
    const d = new Date(lastTs);
    if (!isNaN(d.getTime())) s.endTime = localTime(d);
  }

  s.toolsUsed = [...tools].sort();
  s.filesTouched = [...files];
  s.commitCommands = commits;
  s.isEmpty = s.userMessageCount === 0 || (s.userMessageCount < 2 && files.size === 0 && commits.length === 0);
  return s;
}

async function listJsonl(dir) {
  const out = [];
  let entries;
  try {
    entries = await readdir(dir, { withFileTypes: true });
  } catch {
    return out;
  }
  for (const e of entries) {
    if (e.isFile() && e.name.endsWith(".jsonl") && !e.name.startsWith(".")) out.push(join(dir, e.name));
  }
  return out;
}

// ---------------------------------------------------------------------------

async function main() {
  const args = parseArgs(process.argv.slice(2));
  const projectsRoot = join(homedir(), ".claude", "projects");

  let dirs = [];
  let cwdFilter = "";

  if (args.projectDir) {
    dirs = [join(projectsRoot, args.projectDir)];
  } else if (args.repoPath) {
    const repo = resolve(args.repoPath);
    const candidate = join(projectsRoot, sanitizeCwd(repo));
    let exists = false;
    try {
      exists = (await stat(candidate)).isDirectory();
    } catch {}
    if (exists) {
      dirs = [candidate];
    } else {
      // Fallback: sanitization is lossy (both "_" and "-" map to "-"); scan all
      // project dirs and keep only sessions whose recorded cwd matches the repo.
      process.stderr.write(`note: ${candidate} not found; scanning all project dirs filtered by cwd\n`);
      let all;
      try {
        all = await readdir(projectsRoot, { withFileTypes: true });
      } catch {
        throw new Error(`cannot read ${projectsRoot}`);
      }
      dirs = all.filter((e) => e.isDirectory()).map((e) => join(projectsRoot, e.name));
      cwdFilter = repo;
    }
  } else {
    throw new Error("usage: preextract.mjs <repo-path> | --project-dir <name> [--out f] [--from d] [--to d] [--recent n]");
  }

  const sessions = [];
  let skippedSmall = 0;

  for (const dir of dirs) {
    for (const filePath of await listJsonl(dir)) {
      let st;
      try {
        st = await stat(filePath);
      } catch {
        continue;
      }
      if (st.size < args.minBytes) {
        skippedSmall += 1;
        continue;
      }
      const entry = await extractSession(filePath, st);
      if (cwdFilter && entry.cwd !== cwdFilter) continue;
      sessions.push(entry);
    }
  }

  let filtered = sessions;
  if (args.from) filtered = filtered.filter((s) => s.date >= args.from);
  if (args.to) filtered = filtered.filter((s) => s.date <= args.to);

  // Chronological order — backfill writes oldest first.
  filtered.sort((a, b) => (a.date + a.startTime).localeCompare(b.date + b.startTime));
  if (args.recent > 0) filtered = filtered.slice(-args.recent);

  const catalog = {
    schema: "obsidian-project-skills/restore-catalog/v1",
    generatedAt: new Date().toISOString(),
    projectsRoot,
    scanned: dirs.map((d) => basename(d)),
    repoPath: args.repoPath ? resolve(args.repoPath) : "",
    totalSessions: filtered.length,
    emptySessions: filtered.filter((s) => s.isEmpty).length,
    skippedSmallFiles: skippedSmall,
    sessions: filtered,
  };

  const json = JSON.stringify(catalog, null, 2);
  if (args.out) {
    await writeFile(args.out, json + "\n", "utf8");
    process.stderr.write(`catalog written: ${args.out}\n`);
  } else {
    process.stdout.write(json + "\n");
  }
  process.stderr.write(
    `sessions: ${catalog.totalSessions} (empty: ${catalog.emptySessions}, small files skipped: ${skippedSmall})\n`
  );
}

main().catch((err) => {
  process.stderr.write(`error: ${err.message}\n`);
  process.exit(1);
});
