#!/usr/bin/env bash
# PreCompact hook: generate HANDOFF.md before every compact.
# Usage: precompact-handoff.sh [manual|auto]
set -euo pipefail

COMPACT_TYPE="${1:-auto}"
PROJECT_DIR="${CLAUDE_PROJECT_DIR:-$(pwd)}"
cd "$PROJECT_DIR"

source "$(dirname "$0")/lib/handoff-common.sh"

OUT="HANDOFF.md"
TMP="${OUT}.tmp.$$"
NOW="$(date -u +%FT%TZ)"
BRANCH="$(git rev-parse --abbrev-ref HEAD 2>/dev/null || echo unknown)"
SHA="$(git rev-parse --short HEAD 2>/dev/null || echo unknown)"

# Preserve Manual Notes from previous HANDOFF.md
manual_notes=""
if [[ -f "$OUT" ]]; then
  manual_notes="$(awk '/^## Manual Notes$/{flag=1} flag' "$OUT")"
fi

# Helper: git status filtered (no .env, no HANDOFF.md itself)
modified_files() {
  git status --porcelain 2>/dev/null \
    | grep -Ev '\.env|^(\?\?) HANDOFF\.md$' \
    | redact \
    | head -30 \
    || true
}

{
cat <<EOF
# HANDOFF — ${NOW}

## Status
- Branch: ${BRANCH}
- HEAD: ${SHA}
- Compact type: ${COMPACT_TYPE}
- Dirty files: $(git status --porcelain 2>/dev/null | grep -Ev '\.env' | wc -l | tr -d ' ')

## Modified Files
$(modified_files | sed 's/^/  /')

## Recent Diff Stat
$(git diff --stat HEAD~3..HEAD 2>/dev/null | head -40 || git diff --stat HEAD 2>/dev/null | head -40 || echo "  (no diff available)")

## Last 5 Commits
$(git log --oneline --no-decorate -5 2>/dev/null | sed 's/^/  /' || echo "  (no commits)")

## Test / Lint Status
$(safe_head "${PROJECT_DIR}/.omc/state/last-test-result.txt" 1 || echo "  (not run this session)")

## Current Task
$(awk '/^Current:/{print; exit}' "${PROJECT_DIR}/.planning/STATE.md" 2>/dev/null || echo "  (populate manually)")

## Active GSD Phase
$(find .planning/phases -name 'PLAN.md' -newer .planning/phases 2>/dev/null | head -1 || echo "  (none active)")

## GitHub Session Issue
$(iss=$(current_issue); [[ -n "$iss" ]] && gh issue view "$iss" --json number,url -q '"#\(.number) — \(.url)"' 2>/dev/null || echo "  (none — set with: echo N > .claude/state/current-issue.txt)")

## Do Not Repeat

<!-- Edit this block with your project's immutable lessons. Examples below. -->

- All code changes go on a feature branch first; planning docs may go directly to main.
- The \`## Manual Notes\` section below is preserved across compactions. Add \`<!-- pin -->\` to lift a line into Do Not Repeat next compact.

<!-- Add your project-specific rules here, e.g.:
- <framework> is synchronous — wrap every call with asyncio.to_thread().
- Domain exceptions → routers map to HTTP. Never let them hit the default 500 handler.
- <library> version X.Y only — Z.x is alpha, do not use.
-->

EOF

# Preserve or seed Manual Notes
if [[ -n "$manual_notes" ]]; then
  echo "$manual_notes"
else
  cat <<'EOF'
## Manual Notes

_(Anything written here survives every compact. Tag a line with `<!-- pin -->` to also lift it into Do Not Repeat.)_
EOF
fi

} | redact > "$TMP"

# Enforce 12 KB cap — trim Recent Diff Stat if needed
size=$(wc -c < "$TMP")
if (( size > 12288 )); then
  python3 -c "
import re, sys
txt = open('$TMP').read()
txt = re.sub(r'(## Recent Diff Stat\n).*?(\n## )', r'\1  (truncated to fit size limit)\n\2', txt, flags=re.DOTALL)
open('$TMP', 'w').write(txt)
" 2>/dev/null || true
fi

# Archive the prior HANDOFF.md before overwriting, so /catchup can show drift signals.
if [[ -f "$OUT" ]]; then
  mkdir -p .handoff-history
  cp "$OUT" ".handoff-history/${NOW//:/-}.md" 2>/dev/null || true
  # Keep only the 20 most recent archives.
  ls -1t .handoff-history/*.md 2>/dev/null | tail -n +21 | xargs -I {} rm -f {} 2>/dev/null || true
fi

mv "$TMP" "$OUT"
printf 'precompact-handoff: wrote %s (%d bytes)\n' "$OUT" "$(wc -c < "$OUT")" >&2
