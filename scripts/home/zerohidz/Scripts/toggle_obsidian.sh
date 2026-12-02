#!/bin/bash
# Obsidian kapalıysa aç; çalışıyorsa workspace'ini bir kez göster/gizle.
set -euo pipefail

# Açılış sırasında tekrar basılırsa ikinci bir açılış/toggle başlatma.
exec 9>"${XDG_RUNTIME_DIR:?}/obsidian-toggle.lock"
flock -n 9 || exit 0

obsidian_window() {
  hyprctl clients -j | jq -c 'first(.[] | select(.class == "md.obsidian.Obsidian" or .class == "obsidian")) // empty'
}

window=$(obsidian_window)
if [[ -z $window ]]; then
  state_dir="${XDG_STATE_HOME:-$HOME/.local/state}/obsidian-toggle"
  mkdir -p "$state_dir"
  # Launcher's child must not inherit the lock for the app's lifetime.
  setsid uwsm-app -- obsidian 9>&- < /dev/null > "$state_dir/launch.log" 2>&1 &
  disown
  for ((i = 0; i < 100; i++)); do
    sleep 0.2
    window=$(obsidian_window)
    [[ -n $window ]] && break
  done
  if [[ -z $window ]]; then
    notify-send "Obsidian açılamadı" "Açılış kaydı: $state_dir/launch.log" || true
    exit 1
  fi
fi

workspace=$(jq -r '.workspace.name' <<< "$window")
if [[ $workspace == special:* ]]; then
  # Hyprland 0.57 reports workspace names/addresses, not numeric IDs.
  # Target Obsidian's workspace explicitly, independently of other scratchpads.
  name=$(jq -Rn --arg name "${workspace#special:}" '$name')
  hyprctl dispatch "hl.dsp.workspace.toggle_special($name)" >/dev/null
else
  # If manually moved to a normal workspace, bring that window into focus.
  address=$(jq -r '.address' <<< "$window")
  hyprctl dispatch "hl.dsp.focus({ window = \"address:$address\" })" >/dev/null
fi

# Ignore overlapping presses while the workspace animation finishes.
sleep 0.4
