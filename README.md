# claude-context-kit

A lightweight context-preservation system for Claude Code. Prevents the "lost context after compact" problem by automatically generating and injecting structured session snapshots.

## What it does

| When | What |
|------|------|
| Before every `/compact` | Generates `HANDOFF.md` — git state, modified files, current task, project rules |
| At session start | Injects first 80 lines of `HANDOFF.md` as system context; skips if branch changed |
| At session end | Appends an audit comment to the current GitHub session issue |
| On demand | `/catchup` skill loads full context: HANDOFF.md + diff + issue comments |

## Install

### 1. Copy hooks into your project

```bash
cp -r .claude/hooks your-project/.claude/
cp -r .claude/settings.json your-project/.claude/   # or merge manually
cp bin/catchup your-project/bin/
chmod +x your-project/bin/catchup
```

### 2. Install the /catchup skill globally

```bash
cp -r skills/catchup ~/.claude/skills/
```

### 3. Make hook scripts executable

```bash
chmod +x your-project/.claude/hooks/*.sh
chmod +x your-project/.claude/hooks/lib/*.sh
```

### 4. Add to .gitignore

```
HANDOFF.md
.handoff-history/
.claude/state/
```

### 5. Customize Do Not Repeat

Edit `.claude/hooks/precompact-handoff.sh` — find the `## Do Not Repeat` block and add your project's immutable rules (gotchas, conventions, banned patterns).

### 6. Optional: start a GitHub session issue

```bash
gh issue create --label "session" \
  --title "Session: $(git branch --show-current) $(date +%Y-%m-%d)" \
  --body-file HANDOFF.md
echo <issue-number> > .claude/state/current-issue.txt
```

Each session end will append an audit comment automatically.

## Usage

### Automatic (zero effort)
Just work normally. `HANDOFF.md` is generated before every compact and injected at every session start.

### Skip injection for a fresh-start session
```bash
OMC_SKIP_HOOKS=sessionstart-context claude
```

### Deep context restore after branch switch or long break
Type `/catchup` in Claude Code, or:
```bash
bash bin/catchup          # full HANDOFF + modified files + issue comments
bash bin/catchup branch   # commits and diff vs main
bash bin/catchup full     # everything + directory structure
bash bin/catchup files "*.py"  # git history for matching files
```

## How HANDOFF.md works

`HANDOFF.md` is regenerated before every compact (never tracked in git). It contains:

- **Status** — branch, HEAD SHA, compact type, dirty file count
- **Modified Files** — git status (secrets redacted)
- **Recent Diff Stat** — last 3 commits diff summary
- **Last 5 Commits** — oneline log
- **Test / Lint Status** — from `.omc/state/last-test-result.txt` if present
- **Current Task** — from `.planning/STATE.md` if present
- **GitHub Session Issue** — link to audit issue
- **Do Not Repeat** — your project's immutable lessons (edit in the hook)
- **Manual Notes** — survives every compact; tag a line `<!-- pin -->` to auto-promote to Do Not Repeat

## Files

```
.claude/
  hooks/
    precompact-handoff.sh   # PreCompact: generates HANDOFF.md
    sessionstart-context.sh # SessionStart: injects HANDOFF.md as system context
    stop-issue-comment.sh   # Stop: appends audit comment to GitHub issue
    lib/
      handoff-common.sh     # Shared helpers (redact, current_issue, safe_head)
  settings.json             # Hook wiring template
bin/
  catchup                   # Deep context restore script
skills/
  catchup/
    SKILL.md                # /catchup skill definition (install to ~/.claude/skills/)
```

## Requirements

- Claude Code with hooks support
- `git`
- `gh` CLI (optional, for GitHub issue audit log)
- `python3` (optional, for HANDOFF.md size trimming)

## License

MIT
