#!/usr/bin/env bash

# SUPER + BACKSPACE. Odaklı pencere neovide/kitty ise, Hyprland'in "opaque" prop'u
# yetmiyor: Hyprland "opaque" sadece compositor'ın pencereyi arkasındakiyle
# blend etmesini engelliyor, ama pencerenin kendi buffer'ındaki piksel rengi
# opacity ile zaten karışmış oluyor (premultiplied), o yüzden renkler solgun
# kalıyor. Bu yüzden neovide'de g:neovide_opacity, kitty'de background_opacity'i
# RPC ile 1.0'a çekip gerçek tam opaklık sağlıyoruz. kitty tarafı
# dynamic_background_opacity yes gerektirir (kitty.conf).

win=$(hyprctl activewindow -j)
class=$(echo "$win" | jq -r '.class')
addr=$(echo "$win" | jq -r '.address')
win_pid=$(echo "$win" | jq -r '.pid')

if [ "$class" = "neovide" ]; then
  nvim_pid=$(pgrep -P "$win_pid" nvim | head -1)
  sock="/run/user/$(id -u)/nvim.${nvim_pid}.0"

  if [ -S "$sock" ]; then
    cur=$(nvim --server "$sock" --remote-expr "get(g:, 'neovide_opacity', 1.0)" 2>/dev/null)
    if awk -v c="${cur:-1.0}" 'BEGIN{exit !(c>=0.99)}'; then
      new=0.95
    else
      new=1.0
    fi
    nvim --server "$sock" --remote-expr "execute('let g:neovide_opacity = $new')" >/dev/null 2>&1
  fi
elif [ "$class" = "kitty" ]; then
  sock="$XDG_RUNTIME_DIR/omarchy-kitty-${win_pid}"
  state="$XDG_RUNTIME_DIR/kitty-opaque-${addr}"

  if [ -S "$sock" ]; then
    if [ -f "$state" ]; then
      kitty @ --to "unix:$sock" set-background-opacity 0.95 >/dev/null 2>&1
      rm -f "$state"
    else
      kitty @ --to "unix:$sock" set-background-opacity 1.0 >/dev/null 2>&1
      touch "$state"
    fi
  fi
  exit 0
fi

hyprctl dispatch "hl.dsp.window.set_prop({ window = \"address:$addr\", prop = \"opaque\", value = \"toggle\" })" >/dev/null 2>&1 || \
  hyprctl dispatch setprop "address:$addr" opaque toggle
