#!/usr/bin/env bash
set -euo pipefail

cliphist list 2>/dev/null | head -n 5 | jq -R -s -c '
  split("\n")
  | map(select(length > 0))
  | map(
      capture("^(?<id>[^\t]+)\t(?<text>.*)$")
      | {
          id: .id,
          label: (if (.text | length) > 30 then (.text[0:30] + "...") else .text end)
        }
    )
' || echo '[]'
