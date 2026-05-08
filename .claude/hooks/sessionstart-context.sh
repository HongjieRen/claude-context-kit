#!/usr/bin/env bash
# SessionStart hook: inject HANDOFF.md head + context index into Claude's view.
# Runs FIRST in SessionStart array — before session-restore and auto-memory.
set -euo pipefail

PROJECT_DIR="${CLAUDE_PROJECT_DIR:-$(pwd)}"
cd "$PROJECT_DIR"

# OMC kill-switch support
if [[ ",${OMC_SKIP_HOOKS:-}," == *",sessionstart-context,"* ]]; then
  printf 'session-context: skipped (OMC_SKIP_HOOKS)\n' >&2
  exit 0
fi

# Branch staleness detection — skip injection if HANDOFF.md is from a different branch
if [[ -f "HANDOFF.md" ]]; then
  handoff_branch=$(grep -m1 '^- Branch: ' HANDOFF.md | awk '{print $NF}' 2>/dev/null || true)
  current_branch=$(git rev-parse --abbrev-ref HEAD 2>/dev/null || echo "")
  if [[ -n "$handoff_branch" && -n "$current_branch" && "$current_branch" != "$handoff_branch" ]]; then
    printf 'session-context: HANDOFF.md is from branch "%s", current is "%s" — skipping stale injection (run /catchup to restore)\n' \
      "$handoff_branch" "$current_branch" >&2
    exit 0
  fi
fi

HEAD_LINES=80

echo "=== SESSION CONTEXT (auto-injected) ==="
echo ""

if [[ -f "HANDOFF.md" ]]; then
  head -n "$HEAD_LINES" HANDOFF.md
  total=$(wc -l < HANDOFF.md)
  if (( total > HEAD_LINES )); then
    echo ""
    echo "--- (HANDOFF.md continues — $(( total - HEAD_LINES )) more lines; read full: cat HANDOFF.md) ---"
  fi
else
  echo "HANDOFF.md not found — will be created on next /compact or PreCompact trigger."
fi

echo ""
echo "## Context index"
echo "| File | Purpose |"
echo "|------|---------|"
echo "| HANDOFF.md      | Compact-survival snapshot (this file, full version) |"
echo "| CLAUDE.md       | Project conventions, stack, anti-patterns |"

# Optional project files — uncomment as needed:
# echo "| DESIGN.md           | Visual/UI tokens |"
# echo "| .planning/STATE.md  | Current task pointer |"
# echo "| .planning/ROADMAP.md| Phase/milestone roadmap |"
# echo "| .omc/notepad.md     | OMC scratchpad |"

iss_file="${PROJECT_DIR}/.claude/state/current-issue.txt"
if [[ -f "$iss_file" ]]; then
  iss=$(cat "$iss_file" | tr -d '[:space:]')
  echo "| gh issue view ${iss}  | Current session issue (audit log) |"
fi

echo ""
echo "=== END SESSION CONTEXT ==="

printf 'session-context: injected HANDOFF.md (%d lines)\n' "$(wc -l < HANDOFF.md 2>/dev/null || echo 0)" >&2
