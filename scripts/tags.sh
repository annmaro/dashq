#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")" && pwd)"
TAGS_JQ="${DASHQ_TAGS_JQ:-$SCRIPT_DIR/tags.jq}"

emit_niri() {
  niri msg -j workspaces 2>/dev/null | jq -c '
    sort_by(.idx)
    | reduce .[] as $w ({};
        .[($w.idx | tostring)] = (
          if $w.is_urgent then "urgent"
          elif ($w.is_focused or $w.is_active) then "active"
          elif ($w.active_window_id != null) then "occupied"
          else "empty"
          end
        )
      )
  ' 2>/dev/null || echo '{}'
}

emit_hypr() {
  local active_id
  active_id="$(hyprctl activeworkspace -j 2>/dev/null | jq -r '.id // 1' 2>/dev/null || echo 1)"
  hyprctl workspaces -j 2>/dev/null | jq -c --argjson active "${active_id:-1}" '
    ([1, 2, 3] + [.[].id | select(. > 0)]) | unique | sort as $ids
    | . as $ws
    | reduce $ids[] as $id ({};
        ($ws | map(select(.id == $id)) | .[0]) as $w
        | .[($id | tostring)] = (
            if $id == $active then "active"
            elif ($w != null and ($w.windows // 0) > 0) then "occupied"
            else "empty"
            end
          )
      )
  ' 2>/dev/null || echo '{}'
}

emit_sway() {
  swaymsg -t get_workspaces 2>/dev/null | jq -c '
    ([1, 2, 3] + [.[] | .num | select(. > 0)]) | unique | sort as $ids
    | . as $ws
    | reduce $ids[] as $id ({};
        ($ws | map(select(.num == $id)) | .[0]) as $w
        | .[($id | tostring)] = (
            if $w == null then "empty"
            elif $w.urgent then "urgent"
            elif $w.focused then "active"
            elif $w.visible then "active"
            else "occupied"
            end
          )
      )
  ' 2>/dev/null || echo '{}'
}

if [ -n "${NIRI_SOCKET:-}" ] && command -v niri >/dev/null 2>&1; then
  emit_niri
  stdbuf -oL niri msg -j event-stream 2>/dev/null | while IFS= read -r line; do
    case "$line" in
      *Workspace*|*workspace*) emit_niri ;;
    esac
  done
elif [ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ] && command -v hyprctl >/dev/null 2>&1; then
  emit_hypr
  HYPR_SOCK="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}/hypr/${HYPRLAND_INSTANCE_SIGNATURE}/.socket2.sock"
  if command -v socat >/dev/null 2>&1 && [ -S "$HYPR_SOCK" ]; then
    socat -U - "UNIX-CONNECT:$HYPR_SOCK" 2>/dev/null | while IFS= read -r line; do
      case "$line" in
        workspace*|focusedmon*|createworkspace*|destroyworkspace*|openwindow*|closewindow*|movewindow*)
          emit_hypr
          ;;
      esac
    done
  else
    while sleep 0.5; do
      emit_hypr
    done
  fi
elif [ -n "${SWAYSOCK:-}" ] && command -v swaymsg >/dev/null 2>&1; then
  emit_sway
  swaymsg -t subscribe -m '["workspace"]' 2>/dev/null | while IFS= read -r _; do
    emit_sway
  done
elif command -v mmsg >/dev/null 2>&1 && [ -r "$TAGS_JQ" ]; then
  mmsg get all-tags 2>/dev/null | jq -c -f "$TAGS_JQ" || echo '{"1":"empty","2":"empty","3":"empty"}'
  stdbuf -oL mmsg watch all-tags 2>/dev/null | jq --unbuffered -c -f "$TAGS_JQ"
else
  echo '{}'
fi
