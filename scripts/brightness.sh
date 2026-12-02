#!/usr/bin/env bash
set -euo pipefail

pct=$(brightnessctl -m 2>/dev/null | cut -d, -f4 | tr -d '%')
echo "${pct:-0}"
