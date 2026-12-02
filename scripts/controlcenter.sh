#!/usr/bin/env bash
set -euo pipefail

RUNTIME_DIR="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}"
STATE_DIR="${XDG_STATE_HOME:-$HOME/.local/state}/dashq"
LAYOUT_FILE="$STATE_DIR/controlcenter-layout.json"
DND_FILE="$RUNTIME_DIR/dashq-dnd"

cmd="${1:-status}"

format_uptime() {
  local secs
  secs=$(cut -d. -f1 /proc/uptime)
  local days=$((secs / 86400))
  local hours=$(((secs % 86400) / 3600))
  local mins=$(((secs % 3600) / 60))
  if [ "$days" -gt 0 ]; then
    printf "up %dd %dh %dm" "$days" "$hours" "$mins"
  elif [ "$hours" -gt 0 ]; then
    printf "up %dh %dm" "$hours" "$mins"
  else
    printf "up %dm" "$mins"
  fi
}

case "$cmd" in
  status)
    user_name="${USER:-$(whoami)}"
    user_icon=""
    icon_path=$(busctl -j get-property org.freedesktop.Accounts "/org/freedesktop/Accounts/User$(id -u)" org.freedesktop.Accounts.User IconFile 2>/dev/null | jq -r '.data // empty' || true)
    if [ -n "$icon_path" ] && [ -r "$icon_path" ]; then
      user_icon="$icon_path"
    elif [ -r "$HOME/.face" ]; then
      user_icon="$HOME/.face"
    fi
    host_name="$(uname -n 2>/dev/null || echo "linux")"
    desktop_name="${XDG_CURRENT_DESKTOP:-unknown}"
    uptime_str="$(format_uptime)"

    bright_pct=$(brightnessctl -m 2>/dev/null | cut -d, -f4 | tr -d '%' || true)
    if ! [[ "$bright_pct" =~ ^[0-9]+$ ]]; then
      bright_pct=50
    fi

    wifi_radio=$(nmcli radio wifi 2>/dev/null || echo "disabled")
    if [ "$wifi_radio" = "enabled" ]; then
      wifi_enabled=true
    else
      wifi_enabled=false
    fi

    wifi_line=$(nmcli -t -f ACTIVE,SSID,SIGNAL dev wifi 2>/dev/null | awk -F: '$1=="yes" {print $2 "\t" $3; exit}' || true)
    wifi_ssid=""
    wifi_signal=""
    if [ -n "$wifi_line" ]; then
      wifi_ssid=$(printf '%s' "$wifi_line" | cut -f1)
      wifi_signal=$(printf '%s' "$wifi_line" | cut -f2)
    fi

    bt_enabled=false
    bt_device=""
    if bluetoothctl show 2>/dev/null | grep -q "Powered: yes"; then
      bt_enabled=true
      bt_device=$(bluetoothctl devices Connected 2>/dev/null | head -n1 | cut -d' ' -f3- || true)
    fi

    if [ -f "$DND_FILE" ]; then
      dnd_on=true
    else
      dnd_on=false
    fi

    if pgrep -x wlsunset >/dev/null 2>&1; then
      night_on=true
    else
      night_on=false
    fi

    vpn_name=$(nmcli -t -f NAME,TYPE connection show --active 2>/dev/null | awk -F: '$2=="vpn" || $2=="wireguard" {print $1; exit}' || true)

    disk_text=$(df -h / 2>/dev/null | awk 'NR==2 {printf "%s / %s (%s)", $3, $2, $5}' || echo "N/A")

    jq -nc \
      --arg user "$user_name" \
      --arg userIcon "$user_icon" \
      --arg host "$host_name" \
      --arg desktop "$desktop_name" \
      --arg uptime "$uptime_str" \
      --argjson brightness "$bright_pct" \
      --argjson wifiEnabled "$wifi_enabled" \
      --arg wifiSsid "$wifi_ssid" \
      --arg wifiSignal "$wifi_signal" \
      --argjson btEnabled "$bt_enabled" \
      --arg btDevice "$bt_device" \
      --argjson dnd "$dnd_on" \
      --argjson nightMode "$night_on" \
      --arg vpnName "$vpn_name" \
      --arg diskText "$disk_text" \
      '{
        user: $user,
        userIcon: $userIcon,
        host: $host,
        desktop: $desktop,
        uptime: $uptime,
        brightness: $brightness,
        wifiEnabled: $wifiEnabled,
        wifiSsid: $wifiSsid,
        wifiSignal: $wifiSignal,
        btEnabled: $btEnabled,
        btDevice: $btDevice,
        dnd: $dnd,
        nightMode: $nightMode,
        vpnName: $vpnName,
        diskText: $diskText
      }'
    ;;
  toggle-wifi)
    if [ "$(nmcli radio wifi 2>/dev/null || echo "disabled")" = "enabled" ]; then
      nmcli radio wifi off >/dev/null 2>&1 || true
    else
      nmcli radio wifi on >/dev/null 2>&1 || true
    fi
    ;;
  toggle-bt)
    if bluetoothctl show 2>/dev/null | grep -q "Powered: yes"; then
      bluetoothctl power off >/dev/null 2>&1 || true
    else
      bluetoothctl power on >/dev/null 2>&1 || true
    fi
    ;;
  toggle-dnd)
    if [ -f "$DND_FILE" ]; then
      rm -f "$DND_FILE"
      fnottctl unpause >/dev/null 2>&1 || true
    else
      touch "$DND_FILE"
      fnottctl pause >/dev/null 2>&1 || true
    fi
    ;;
  toggle-night)
    if command -v toggle-night-mode >/dev/null 2>&1; then
      toggle-night-mode >/dev/null 2>&1 || true
    elif pgrep -x wlsunset >/dev/null 2>&1; then
      pkill -x wlsunset >/dev/null 2>&1 || true
    elif command -v wlsunset >/dev/null 2>&1; then
      nohup wlsunset >/dev/null 2>&1 &
    fi
    ;;
  toggle-vpn)
    active_vpn=$(nmcli -t -f NAME,TYPE connection show --active 2>/dev/null | awk -F: '$2=="vpn" || $2=="wireguard" {print $1; exit}' || true)
    if [ -n "$active_vpn" ]; then
      nmcli connection down "$active_vpn" >/dev/null 2>&1 || true
    else
      first_vpn=$(nmcli -t -f NAME,TYPE connection show 2>/dev/null | awk -F: '$2=="vpn" || $2=="wireguard" {print $1; exit}' || true)
      if [ -n "$first_vpn" ]; then
        nmcli connection up "$first_vpn" >/dev/null 2>&1 || true
      else
        echo "NO_VPN"
      fi
    fi
    ;;
  layout-get)
    if [ -s "$LAYOUT_FILE" ] && jq -e 'type == "array"' "$LAYOUT_FILE" >/dev/null 2>&1; then
      cat "$LAYOUT_FILE"
    else
      echo "[]"
    fi
    ;;
  layout-save)
    mkdir -p "$STATE_DIR"
    payload="${2:-[]}"
    if printf '%s\n' "$payload" | jq -e 'type == "array"' >/dev/null 2>&1; then
      printf '%s\n' "$payload" > "$LAYOUT_FILE"
    fi
    ;;
  layout-export)
    mkdir -p "$STATE_DIR"
    payload="${2:-[]}"
    if printf '%s\n' "$payload" | jq -e 'type == "array"' >/dev/null 2>&1; then
      formatted="$(printf '%s\n' "$payload" | jq '.')"
      printf '%s\n' "$formatted" > "$LAYOUT_FILE"
      printf '%s\n' "$formatted" | wl-copy 2>/dev/null || true
      printf '%s\n' "$LAYOUT_FILE"
    else
      echo "INVALID_JSON" >&2
      exit 1
    fi
    ;;
  *)
    echo "Unknown command: $cmd" >&2
    exit 1
    ;;
esac
