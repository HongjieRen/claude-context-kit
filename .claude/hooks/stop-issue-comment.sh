#!/usr/bin/env bash
# Stop hook: append audit comment to current GitHub session-issue.
# Runs AFTER auto-memory sync.
set -euo pipefail

PROJECT_DIR="${CLAUDE_PROJECT_DIR:-$(pwd)}"
cd "$PROJECT_DIR"

iss_file="${PROJECT_DIR}/.claude/state/current-issue.txt"
[[ -f "$iss_file" ]] || exit 0

iss=$(cat "$iss_file" | tr -d '[:space:]')
[[ -n "$iss" ]] || exit 0

# Verify issue is still open
state=$(gh issue view "$iss" --json state -q .state 2>/dev/null || echo "")
if [[ "$state" != "OPEN" ]]; then
  printf 'stop-issue-comment: issue #%s is %s — clearing tracker\n' "$iss" "${state:-unknown}" >&2
  rm -f "$iss_file"
  exit 0
fi

NOW="$(date -u +%FT%TZ)"
SHA="$(git rev-parse --short HEAD 2>/dev/null || echo unknown)"
BRANCH="$(git rev-parse --abbrev-ref HEAD 2>/dev/null || echo unknown)"
CHANGED="$(git diff --name-only HEAD~1 2>/dev/null | head -10 | tr '\n' ', ' | sed 's/,$//')"
TEST_STATUS="$(tail -1 "${PROJECT_DIR}/.omc/state/last-test-result.txt" 2>/dev/null || echo "(not run)")"
LAST_COMMIT="$(git log --oneline --no-decorate -1 2>/dev/null || echo "(no commits)")"

TMP=$(mktemp)
cat > "$TMP" <<EOF
### ${NOW} — session-end

- HEAD: ${SHA} (${BRANCH})
- Modified: ${CHANGED:-none}
- Tests: ${TEST_STATUS}
- Last commit: ${LAST_COMMIT}
EOF

gh issue comment "$iss" --body-file "$TMP" 2>/dev/null \
  && printf 'stop-issue-comment: commented on #%s\n' "$iss" >&2 \
  || printf 'stop-issue-comment: failed to comment on #%s (non-fatal)\n' "$iss" >&2

rm -f "$TMP"
exit 0
