#!/usr/bin/env bash
set -euo pipefail

RUNTIME_DIR="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}"
LOG_FILE="$RUNTIME_DIR/dashq-notifications.jsonl"
mkdir -p "$RUNTIME_DIR"
touch "$LOG_FILE"

today="$(date +%Y-%m-%d)"
if [ -s "$LOG_FILE" ]; then
  tmp="$(mktemp "$RUNTIME_DIR/dashq-notifications.XXXXXX")"
  jq -c --arg today "$today" 'select(.date == $today)' "$LOG_FILE" > "$tmp" 2>/dev/null || true
  cat "$tmp" > "$LOG_FILE"
  rm -f "$tmp"
fi

busctl --user monitor --json=short \
  --match="type='method_call',interface='org.freedesktop.Notifications',member='Notify'" |
while IFS= read -r line; do
  today="$(date +%Y-%m-%d)"
  now_time="$(date +%H:%M)"
  nid="$(date +%s%N)"

  entry="$(printf '%s\n' "$line" | jq -c \
    --arg id "$nid" \
    --arg date "$today" \
    --arg time "$now_time" '
    select(.member == "Notify" and (.payload.data | type == "array") and (.payload.data | length >= 5))
    | {
        id: $id,
        date: $date,
        time: $time,
        app: ((.payload.data[0] // "") | if . == "" then "System" else . end),
        summary: (.payload.data[3] // ""),
        body: (.payload.data[4] // ""),
        urgency: (.payload.data[6].urgency.data // 1)
      }
  ' 2>/dev/null || true)"

  if [ -n "$entry" ]; then
    printf '%s\n' "$entry" >> "$LOG_FILE"
  fi
done
