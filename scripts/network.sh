#!/usr/bin/env bash
set -euo pipefail

cmd="${1:-status}"

get_status() {
  local wifi_radio wifi_enabled eth_conn eth_name wifi_dev ip_addr active_ssid active_sig
  wifi_radio="$(nmcli radio wifi 2>/dev/null || echo "disabled")"
  if [ "$wifi_radio" = "enabled" ]; then
    wifi_enabled=true
  else
    wifi_enabled=false
  fi

  eth_name="$(nmcli -t -f NAME,TYPE,STATE connection show --active 2>/dev/null | awk -F: '$2=="802-3-ethernet" && $3=="activated" {print $1; exit}' || true)"
  if [ -n "$eth_name" ]; then
    eth_conn=true
  else
    eth_conn=false
  fi

  wifi_dev="$(nmcli -t -f DEVICE,TYPE device status 2>/dev/null | awk -F: '$2=="wifi" {print $1; exit}' || true)"
  ip_addr=""
  if [ -n "$wifi_dev" ]; then
    ip_addr="$(nmcli -t -f IP4.ADDRESS device show "$wifi_dev" 2>/dev/null | awk -F: 'NR==1 {sub(/\/.*/, "", $2); print $2}' || true)"
  fi
  if [ -z "$ip_addr" ] && [ "$eth_conn" = "true" ]; then
    local eth_dev
    eth_dev="$(nmcli -t -f DEVICE,TYPE,STATE device status 2>/dev/null | awk -F: '$2=="ethernet" && $3=="connected" {print $1; exit}' || true)"
    if [ -n "$eth_dev" ]; then
      ip_addr="$(nmcli -t -f IP4.ADDRESS device show "$eth_dev" 2>/dev/null | awk -F: 'NR==1 {sub(/\/.*/, "", $2); print $2}' || true)"
    fi
  fi

  local saved_json networks_json
  saved_json="$(nmcli -t -f NAME,TYPE connection show 2>/dev/null | awk -F: '$2=="802-11-wireless" {print $1}' | jq -R -s -c 'split("\n") | map(select(length > 0))' || echo '[]')"

  if [ "$wifi_enabled" = "true" ]; then
    networks_json="$(nmcli -t -f IN-USE,SSID,SIGNAL,SECURITY device wifi list 2>/dev/null | jq -R -s -c --argjson saved "$saved_json" '
      split("\n")
      | map(select(length > 0))
      | map(
          split(":")
          | {
              active: (.[0] == "*"),
              ssid: (.[1] // ""),
              signal: ((.[2] // "0") | tonumber? // 0),
              security: (.[3] // ""),
              saved: ((.[1] // "") as $s | ($saved | index($s)) != null)
            }
        )
      | map(select(.ssid != ""))
      | group_by(.ssid)
      | map(
          (map(select(.active)) | .[0]) // (sort_by(-.signal) | .[0])
        )
      | sort_by((if .active then 0 else 1 end), (if .saved then 0 else 1 end), -.signal)
      | .[0:25]
    ' || echo '[]')"
  else
    networks_json='[]'
  fi

  active_ssid="$(printf '%s' "$networks_json" | jq -r 'map(select(.active)) | .[0].ssid // ""')"
  active_sig="$(printf '%s' "$networks_json" | jq -r 'map(select(.active)) | .[0].signal // 0')"

  jq -nc \
    --argjson wifiEnabled "$wifi_enabled" \
    --argjson ethernetConnected "$eth_conn" \
    --arg ethernetName "$eth_name" \
    --arg ssid "$active_ssid" \
    --argjson signal "$active_sig" \
    --arg ip "$ip_addr" \
    --argjson networks "$networks_json" \
    '{
      wifiEnabled: $wifiEnabled,
      ethernetConnected: $ethernetConnected,
      ethernetName: $ethernetName,
      ssid: $ssid,
      signal: $signal,
      ip: $ip,
      networks: $networks
    }'
}

case "$cmd" in
  status)
    get_status
    ;;
  scan)
    nmcli device wifi rescan >/dev/null 2>&1 || true
    sleep 1
    get_status
    ;;
  toggle-wifi)
    if [ "$(nmcli radio wifi 2>/dev/null || echo "disabled")" = "enabled" ]; then
      nmcli radio wifi off >/dev/null 2>&1 || true
    else
      nmcli radio wifi on >/dev/null 2>&1 || true
    fi
    get_status
    ;;
  connect)
    ssid="${2:-}"
    password="${3:-}"
    if [ -z "$ssid" ]; then
      echo '{"ok":false,"error":"Missing SSID"}'
      exit 1
    fi
    if [ -n "$password" ]; then
      if out="$(nmcli device wifi connect "$ssid" password "$password" 2>&1)"; then
        printf '{"ok":true,"ssid":%s}\n' "$(printf '%s' "$ssid" | jq -Rs .)"
      else
        printf '{"ok":false,"error":%s}\n' "$(printf '%s' "$out" | jq -Rs .)"
      fi
    else
      if out="$(nmcli device wifi connect "$ssid" 2>&1)"; then
        printf '{"ok":true,"ssid":%s}\n' "$(printf '%s' "$ssid" | jq -Rs .)"
      else
        printf '{"ok":false,"error":%s}\n' "$(printf '%s' "$out" | jq -Rs .)"
      fi
    fi
    ;;
  disconnect)
    wifi_dev="$(nmcli -t -f DEVICE,TYPE device status 2>/dev/null | awk -F: '$2=="wifi" {print $1; exit}' || true)"
    if [ -n "$wifi_dev" ]; then
      nmcli device disconnect "$wifi_dev" >/dev/null 2>&1 || true
    fi
    get_status
    ;;
  forget)
    ssid="${2:-}"
    if [ -n "$ssid" ]; then
      nmcli connection delete id "$ssid" >/dev/null 2>&1 || true
    fi
    get_status
    ;;
  *)
    echo "Usage: dashq-network [status|scan|toggle-wifi|connect <ssid> [password]|disconnect|forget <ssid>]" >&2
    exit 1
    ;;
esac
