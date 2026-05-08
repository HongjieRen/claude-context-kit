#!/usr/bin/env bash
# Shared helpers for context-preservation hooks.
# Source this file: source "$(dirname "$0")/lib/handoff-common.sh"

# Redact secrets from stdin, print to stdout
redact() {
  grep -Eiv '(api[_-]?key|secret|token|password|bearer|authorization)[[:space:]]*[:=]' \
  | grep -Ev '^[A-Z_]+=[^[:space:]]{32,}$'
}

# Find current GitHub session issue number (from .claude/state/current-issue.txt)
current_issue() {
  local state_file="${CLAUDE_PROJECT_DIR:-.}/.claude/state/current-issue.txt"
  if [[ -f "$state_file" ]]; then
    cat "$state_file" | tr -d '[:space:]'
  fi
}

# Safely read first N lines of a file; empty string if missing
safe_head() {
  local file="$1" lines="${2:-40}"
  [[ -f "$file" ]] && head -n "$lines" "$file" || true
}
