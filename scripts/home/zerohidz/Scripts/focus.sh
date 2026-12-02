# ~/.local/bin/focus.sh
#!/bin/bash

win_info=$(hyprctl activewindow -j)
group=$(jq -r '.grouped' <<<"$win_info")
group_size=$(jq 'length' <<<"$group")

if [[ "$group_size" -eq 0 ]]; then
  # Not in a group, just move focus as usual
  if [[ "$1" == "left" ]]; then
    hyprctl dispatch 'hl.dsp.focus({direction="l"})'
  else
    hyprctl dispatch 'hl.dsp.focus({direction="r"})'
  fi
  exit 0
fi

# In a group, find the position of the current window
address=$(jq -r '.address' <<<"$win_info")
position=$(jq -r --arg addr "$address" 'map(tostring) | index($addr)' <<<"$group")

if [[ "$1" == "left" ]]; then
  if [[ "$position" -eq 0 ]]; then
    hyprctl dispatch 'hl.dsp.focus({direction="l"})'
  else
    hyprctl dispatch 'hl.dsp.group.prev()'
  fi
else
  last_index=$((group_size - 1))
  if [[ "$position" -eq "$last_index" ]]; then
    hyprctl dispatch 'hl.dsp.focus({direction="r"})'
  else
    hyprctl dispatch 'hl.dsp.group.next()'
  fi
fi
