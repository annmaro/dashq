(([1, 2, 3] + [.all_tags[]?.tags[]?.index]) | unique | sort) as $indices |
[ $indices[] as $idx |
  ([.all_tags[]?.tags[]? | select(.index == $idx)]
   | if length == 0 then "empty"
     elif any(.is_active) then "active"
     elif any(.is_urgent) then "urgent"
     elif (map(.client_count) | add // 0) > 0 then "occupied"
     else "empty"
     end) as $state
  | select($idx <= 3 or $state != "empty")
  | { key: ($idx | tostring), value: $state }
] | from_entries
