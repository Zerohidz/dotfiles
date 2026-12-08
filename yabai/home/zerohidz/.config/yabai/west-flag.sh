#!/bin/sh
# Ctrl+H/J/K/L karari icin yonlerde pencere olup olmadigini hesaplar.
#
# west_window=1 -> Karabiner ctrl+h'i yabai "window --focus west"e yonlendirir.
# west_window=0 -> Karabiner tusa dokunmaz; tus uygulamaya native gecer
#                  (yazi: hidden toggle, kabuk: backspace).
#
# Zoom/native fullscreen durumunda da 0 yazilir: kullanici Cmd+F ile buyuttuyse
# ctrl+h pencere degistirmesin, uygulamaya gitsin.
#
# Kullanim: west-flag.sh [pencere-id]   (varsayilan: odakli pencere; teshis icin id)
# Bayraklari stdout'a yazar (yabai signal cagrilarinda cikti yok sayilir).
set -u
YABAI=/opt/homebrew/bin/yabai
JQ=/usr/bin/jq
CLI="/Library/Application Support/org.pqrs/Karabiner-Elements/bin/karabiner_cli"

set_flag() {
    "$CLI" --set-variables "$1" >/dev/null 2>&1 && echo "$1"
}

if [ "$#" -ge 1 ]; then
    win=$("$YABAI" -m query --windows 2>/dev/null | "$JQ" -c --argjson id "$1" '.[] | select(.id == $id)')
else
    win=$("$YABAI" -m query --windows --window 2>/dev/null)
fi

if [ -z "$win" ]; then
    set_flag '{"west_window":0,"east_window":0,"north_window":0,"south_window":0}'
    exit 0
fi

zoom=$(printf '%s' "$win" | "$JQ" -r '(."has-fullscreen-zoom" or ."is-native-fullscreen" or ."has-parent-zoom")')
if [ "$zoom" = "true" ]; then
    set_flag '{"west_window":0,"east_window":0,"north_window":0,"south_window":0}'
    exit 0
fi

# Ayni space'te, sag kenari bizim sol kenarimizin solunda kalan ve dikey olarak
# kesisen pencere = batiya gidilecek hedef.
flags=$("$YABAI" -m query --windows 2>/dev/null | "$JQ" -c --argjson t "$win" '
  [$t | {id, space, x: .frame.x, w: .frame.w, y: .frame.y, h: .frame.h}][0] as $t
  | [.[] | select(.id != $t.id and .space == $t.space and ."is-minimized" != true)] as $windows
  | {
      west_window: (if any($windows[]; (.frame.x + .frame.w) <= ($t.x + 1) and .frame.y < ($t.y + $t.h) and (.frame.y + .frame.h) > $t.y) then 1 else 0 end),
      east_window: (if any($windows[]; .frame.x >= ($t.x + $t.w - 1) and .frame.y < ($t.y + $t.h) and (.frame.y + .frame.h) > $t.y) then 1 else 0 end),
      north_window: (if any($windows[]; (.frame.y + .frame.h) <= ($t.y + 1) and .frame.x < ($t.x + $t.w) and (.frame.x + .frame.w) > $t.x) then 1 else 0 end),
      south_window: (if any($windows[]; .frame.y >= ($t.y + $t.h - 1) and .frame.x < ($t.x + $t.w) and (.frame.x + .frame.w) > $t.x) then 1 else 0 end)
    }')
[ -n "$flags" ] || flags='{"west_window":0,"east_window":0,"north_window":0,"south_window":0}'
set_flag "$flags"
