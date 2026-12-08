# Yabai yön geçişi

`stow --dir=yabai/home --target="$HOME" zerohidz` ile ayarları bağla; var olan dosyalarınla çakışmayı önce gider. Karabiner paketindeki `yabai-directional-focus.json` asset'ini de bağlayıp kuralı etkinleştir. Mevcut profildeki aynı Ctrl+H/J/K/L eşlemelerini devre dışı bırak; aksi halde kurallar çakışır.

Yabai odaklı pencerenin çevresindeki pencereler için Karabiner değişkenlerini günceller. İlgili yönde pencere varsa Ctrl+H/J/K/L ona geçer; yoksa veya pencere tam ekran/zoom durumundaysa tuş uygulamaya gider. Neovide kendi pencere geçişini kullanır. Yabai ve Karabiner kurulu ve çalışır olmalıdır. Yabai yeniden başlatıldığında sinyaller yüklenir.
