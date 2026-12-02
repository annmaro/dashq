#!/usr/bin/env bash
set -euo pipefail

read -r _ u1 n1 s1 i1 w1 q1 sq1 st1 _ < /proc/stat
total1=$((u1 + n1 + s1 + i1 + w1 + q1 + sq1 + st1))
idle1=$((i1 + w1))
sleep 0.25
read -r _ u2 n2 s2 i2 w2 q2 sq2 st2 _ < /proc/stat
total2=$((u2 + n2 + s2 + i2 + w2 + q2 + sq2 + st2))
idle2=$((i2 + w2))

dt=$((total2 - total1))
di=$((idle2 - idle1))
if [ "$dt" -gt 0 ]; then
  cpu=$(( (100 * (dt - di)) / dt ))
else
  cpu=0
fi

mem=$(awk '/MemTotal:/ {t=$2} /MemAvailable:/ {a=$2} END { if (t > 0) printf "%d", ((t - a) * 100) / t; else print 0 }' /proc/meminfo)

temp=0
for hw in /sys/class/hwmon/hwmon*; do
  [ -r "$hw/name" ] || continue
  hw_name=$(cat "$hw/name")
  if [ "$hw_name" = "coretemp" ]; then
    for lbl in "$hw"/temp*_label; do
      [ -r "$lbl" ] || continue
      if [ "$(cat "$lbl")" = "Package id 0" ]; then
        inp="${lbl%_label}_input"
        if [ -r "$inp" ]; then
          raw=$(cat "$inp")
          temp=$((raw / 1000))
          break 2
        fi
      fi
    done
  elif [ "$hw_name" = "k10temp" ] || [ "$hw_name" = "zenpower" ]; then
    for inp in "$hw"/temp1_input; do
      if [ -r "$inp" ]; then
        raw=$(cat "$inp")
        temp=$((raw / 1000))
        break 2
      fi
    done
  fi
done

printf '{"cpu":%d,"temp":%d,"mem":%d}\n' "$cpu" "$temp" "$mem"
