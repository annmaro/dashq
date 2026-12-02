#!/usr/bin/env bash
set -euo pipefail

RUNTIME_DIR="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}"
LOG_FILE="$RUNTIME_DIR/dashq-notifications.jsonl"
cmd="${1:-list}"
today="$(date +%Y-%m-%d)"

case "$cmd" in
  list)
    if [ -s "$LOG_FILE" ]; then
      jq -s -c --arg today "$today" '
        [ .[] | select(.date == $today) ] | reverse
      ' "$LOG_FILE" 2>/dev/null || echo '[]'
    else
      echo '[]'
    fi
    ;;
  clear)
    fnottctl dismiss all >/dev/null 2>&1 || true
    : > "$LOG_FILE"
    echo '[]'
    ;;
  remove)
    target_id="${2:-}"
    if [ -n "$target_id" ] && [ -s "$LOG_FILE" ]; then
      tmp="$(mktemp "$RUNTIME_DIR/dashq-notifications.XXXXXX")"
      jq -c --arg id "$target_id" 'select(.id != $id)' "$LOG_FILE" > "$tmp" 2>/dev/null || true
      cat "$tmp" > "$LOG_FILE"
      rm -f "$tmp"
    fi
    if [ -s "$LOG_FILE" ]; then
      jq -s -c --arg today "$today" '
        [ .[] | select(.date == $today) ] | reverse
      ' "$LOG_FILE" 2>/dev/null || echo '[]'
    else
      echo '[]'
    fi
    ;;
  *)
    echo "Usage: dashq-notifications [list|clear|remove <id>]" >&2
    exit 1
    ;;
esac
