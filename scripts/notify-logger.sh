#!/usr/bin/env bash
set -euo pipefail

RUNTIME_DIR="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}"
LOG_FILE="$RUNTIME_DIR/dashq-notifications.jsonl"
mkdir -p "$RUNTIME_DIR"
touch "$LOG_FILE"

today="$(date +%Y-%m-%d)"
if [ -s "$LOG_FILE" ]; then
  tmp="$(mktemp "$RUNTIME_DIR/dashq-notifications.XXXXXX")"
  python3 -c '
import json, sys
today, src, dst = sys.argv[1], sys.argv[2], sys.argv[3]
kept = []
with open(src, "r", encoding="utf-8", errors="replace") as f:
    for line in f:
        line = line.strip()
        if not line:
            continue
        try:
            obj = json.loads(line)
            if isinstance(obj, dict) and obj.get("date") == today:
                kept.append(json.dumps(obj, separators=(",", ":"), ensure_ascii=False))
        except Exception:
            pass
with open(dst, "w", encoding="utf-8") as f:
    if kept:
        f.write("\n".join(kept) + "\n")
' "$today" "$LOG_FILE" "$tmp" 2>/dev/null || true
  cat "$tmp" > "$LOG_FILE"
  rm -f "$tmp"
fi

dbus-monitor --session "eavesdrop='true',type='method_call',interface='org.freedesktop.Notifications',member='Notify'" |
python3 -u -c '
import json
import sys
import time
from datetime import datetime

log_file = sys.argv[1]

state = None
buf = []
app = ""
summary = ""
body = ""
urgency = 1
in_urgency = False

def strip_str_lines(lines):
    text = "\n".join(lines)
    if text.endswith("\""):
        text = text[:-1]
    return text

def emit():
    now = datetime.now()
    entry = {
        "id": str(time.time_ns()),
        "date": now.strftime("%Y-%m-%d"),
        "time": now.strftime("%H:%M"),
        "app": app if app else "System",
        "summary": summary,
        "body": body,
        "urgency": urgency,
    }
    with open(log_file, "a", encoding="utf-8") as f:
        f.write(json.dumps(entry, separators=(",", ":"), ensure_ascii=False) + "\n")

for raw in sys.stdin:
    line = raw.rstrip("\r\n")

    if line.startswith(("method call ", "method return ", "signal ", "error ")) and " time=" in line:
        if line.startswith("method call ") and "interface=org.freedesktop.Notifications" in line and "member=Notify" in line:
            state = "arg0_wait"
            buf = []
            app = ""
            summary = ""
            body = ""
            urgency = 1
            in_urgency = False
        else:
            state = None
        continue

    if state is None:
        continue

    if state == "arg0_wait":
        if line.startswith("   string \""):
            buf = [line[11:]]
            state = "arg0_app"
    elif state == "arg0_app":
        if line.startswith("   uint32 "):
            app = strip_str_lines(buf)
            state = "arg2_wait"
        else:
            buf.append(line)
    elif state == "arg2_wait":
        if line.startswith("   string \""):
            state = "arg2_icon"
    elif state == "arg2_icon":
        if line.startswith("   string \""):
            buf = [line[11:]]
            state = "arg3_summary"
    elif state == "arg3_summary":
        if line.startswith("   string \""):
            summary = strip_str_lines(buf)
            buf = [line[11:]]
            state = "arg4_body"
        else:
            buf.append(line)
    elif state == "arg4_body":
        if line == "   array [":
            body = strip_str_lines(buf)
            state = "arg5_actions"
        else:
            buf.append(line)
    elif state == "arg5_actions":
        if line == "   ]":
            state = "arg6_wait"
    elif state == "arg6_wait":
        if line == "   array [":
            state = "arg6_hints"
    elif state == "arg6_hints":
        if line == "   ]":
            state = "arg7_timeout"
        else:
            stripped = line.strip()
            if stripped == "string \"urgency\"":
                in_urgency = True
            elif in_urgency:
                if stripped.startswith("variant"):
                    parts = stripped.split()
                    if parts:
                        try:
                            urgency = int(parts[-1])
                        except ValueError:
                            pass
                in_urgency = False
    elif state == "arg7_timeout":
        if line.startswith("   int32 "):
            emit()
            state = None
' "$LOG_FILE"
