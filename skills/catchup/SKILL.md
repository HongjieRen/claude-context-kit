---
name: catchup
version: 0.1.0
description: |
  Deep context restore after compact, branch switch, or long break.
  Runs bin/catchup to load full HANDOFF.md, git state, test results, and
  GitHub issue comments — more than the default 80-line SessionStart injection.
  Scopes: recent (default), branch, full, files <pattern>.
  Triggers: "catchup", "/catchup", "catch up", "context restore", "restore context".
allowed-tools:
  - Bash
  - Read
---

# /catchup — Deep Context Restore

Run the restore script and use the output as your working context.

```bash
bash bin/catchup ${ARGS:-recent}
```

After reading the output, summarize in 3-5 bullets:
- What was in progress
- Last known state (branch, HEAD, modified files)
- Any blockers or notes from HANDOFF.md Manual Notes

Then ask: "Ready to continue — what's next?"

## Scopes

| Invocation | What you get |
|------------|-------------|
| `/catchup` | Full HANDOFF.md + modified files + test result + last 5 issue comments |
| `/catchup branch` | All commits and diffs vs main |
| `/catchup full` | Everything above + directory structure |
| `/catchup files <pattern>` | Recent git history for files matching pattern |

## When to use

- After `/compact` when 80-line default injection isn't enough
- After switching git branches (HANDOFF.md may be from a different branch)
- Starting a work session after a multi-day break
- Orienting a sub-agent about current project state
