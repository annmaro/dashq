#!/usr/bin/env bash
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
XDG_CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"
QS_DIR="$XDG_CONFIG_HOME/quickshell"
QS_TARGET="$QS_DIR/dashq"
DASHQ_CONFIG_DIR="$XDG_CONFIG_HOME/dashq"
DASHQ_CONFIG="$DASHQ_CONFIG_DIR/config.json"
BIN_DIR="$HOME/.local/bin"

mkdir -p "$QS_DIR" "$DASHQ_CONFIG_DIR" "$BIN_DIR"

# Link quickshell/ into ~/.config/quickshell/dashq unless repo itself was cloned there
if [ "$REPO_DIR" = "$QS_TARGET" ]; then
  echo "Repository is already at $QS_TARGET."
  echo "Run with: qs -p $QS_TARGET/quickshell"
elif [ -L "$QS_TARGET" ]; then
  ln -sfn "$REPO_DIR/quickshell" "$QS_TARGET"
  echo "Updated symlink: $QS_TARGET -> $REPO_DIR/quickshell"
elif [ -e "$QS_TARGET" ]; then
  echo "Warning: $QS_TARGET already exists and is not a symlink; skipping link."
else
  ln -s "$REPO_DIR/quickshell" "$QS_TARGET"
  echo "Linked: $QS_TARGET -> $REPO_DIR/quickshell"
fi

# Install helper script symlinks into ~/.local/bin
chmod +x "$REPO_DIR"/scripts/*.sh "$REPO_DIR/scripts/weather.py"

declare -A SCRIPTS=(
  [dashq-brightness]="brightness.sh"
  [dashq-clipboard]="clipboard.sh"
  [dashq-controlcenter]="controlcenter.sh"
  [dashq-lock]="lock.sh"
  [dashq-network]="network.sh"
  [dashq-notifications]="notifications.sh"
  [dashq-notify-logger]="notify-logger.sh"
  [dashq-sysinfo]="sysinfo.sh"
  [dashq-tags]="tags.sh"
  [dashq-weather]="weather.py"
)

for cmd in "${!SCRIPTS[@]}"; do
  ln -sfn "$REPO_DIR/scripts/${SCRIPTS[$cmd]}" "$BIN_DIR/$cmd"
done
echo "Installed helper commands into $BIN_DIR"

# Drop starter config.json if missing
if [ ! -e "$DASHQ_CONFIG" ]; then
  cp "$REPO_DIR/quickshell/config.default.json" "$DASHQ_CONFIG"
  echo "Created starter config: $DASHQ_CONFIG"
else
  echo "Keeping existing config: $DASHQ_CONFIG"
fi

case ":$PATH:" in
  *":$BIN_DIR:"*) ;;
  *)
    echo ""
    echo "Note: $BIN_DIR is not in your PATH. Add it to your shell profile:"
    echo "  export PATH=\"\$HOME/.local/bin:\$PATH\""
    ;;
esac

echo ""
echo "Done! Start dashq with:"
if [ "$REPO_DIR" = "$QS_TARGET" ]; then
  echo "  qs -p $QS_TARGET/quickshell"
else
  echo "  qs -c dashq"
fi
echo ""
echo "Optional: run 'dashq-notify-logger &' in your compositor startup for notification history."
