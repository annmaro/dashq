#!/usr/bin/env bash
set -euo pipefail

QS_BIN="$(command -v qs || command -v quickshell || true)"
if [ -z "$QS_BIN" ]; then
  echo "dashq-lock: quickshell (qs) not found in PATH" >&2
  exit 1
fi

XDG_CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"
DASHQ_QS_DIR="$XDG_CONFIG_HOME/quickshell/dashq"
if [ ! -f "$DASHQ_QS_DIR/lock.qml" ]; then
  SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
  REPO_QS_DIR="$(cd "$SCRIPT_DIR/.." && pwd)/quickshell"
  if [ -f "$REPO_QS_DIR/lock.qml" ]; then
    DASHQ_QS_DIR="$REPO_QS_DIR"
  fi
fi

LOCK_METHOD="lock"
if [ "${1:-}" = "--force" ] || [ "${1:-}" = "-f" ]; then
  LOCK_METHOD="forceLock"
fi

if "$QS_BIN" ipc -p "$DASHQ_QS_DIR" call lock "$LOCK_METHOD" >/dev/null 2>&1; then
  exit 0
fi

exec "$QS_BIN" -p "$DASHQ_QS_DIR/lock.qml"
