# macOS kelime hareketi ve seçimi

Bu paket tüm Karabiner profilini değiştirmez; ilgili iki complex modification rule'unu sağlar. Repo kökünde `stow --dir=karabiner/home --target="$HOME" zerohidz` ile asset'i bağla. Karabiner-Elements → Complex Modifications → Add predefined rule içinden **üç rule'u da etkinleştir**: önce `Terminal word navigation ... (Neovide)`, sonra `Windows word navigation ...`, sonra `Option + H/J/K/L to arrow keys`. Aynı hareketleri eşleyen eski rule'ları kaldır veya devre dışı bırak; Neovide rule'u genel rule'dan önce kalmalı.

- Option+H/J/K/L: ok tuşları (←↓↑→). Shift'lisi (`Option+Shift+H/J/K/L`) seçerek karakter hareketi verir; `Option+Shift+H` eskiden Türkçe klavyede `Ó` üretiyordu.
- Ctrl+Option+H/L: önceki/sonraki kelimeye gider.
- Ctrl+Option+Shift+H/L: önceki/sonraki kelimeye kadar seçer.
- Ctrl+←/→: mevcut kelime hareketi eşlemesini de içerir; macOS sistem kısayolları bunu uygulamadan önce yakalayabilir.

Neovide için Control+ok çıktısı korunur. Kitty genel rule'u kullanır: Option+ok ve Option+Shift+ok. **Kitty'yi Control+ok üreten terminal istisnasına veya genel rule'un exclusion listesine ekleme.** Control+ok macOS Space kısayollarıyla, Control+Shift+ok ise Kitty tab geçişiyle çakışır. Kitty `macos_option_as_alt left` ayarıyla doğrulandı; bu paket Kitty config'ini değiştirmez.

Fish'te seçim için shell paketindeki `.config/fish/conf.d/karabiner-word-selection.fish` de kurulmalı (`stow --dir=shell/home --target="$HOME" zerohidz`; mevcut dosya çakışmalarını önceden değerlendir). Yeni Kitty sekmesi aç veya açık Fish'te `source ~/.config/fish/conf.d/karabiner-word-selection.fish` çalıştır. Normal Option+ok seçimi temizler; Shift ile tekrar hareket seçimi genişletir, ters yön daraltır.

Bu seçim Fish komut satırı bölgesidir; terminal ekran/fare seçimi değildir. Fish'in varsayılan Ctrl+X kısayolu seçili bölgeyi clipboard'a kopyalar; Ctrl+C satırı temizler. Kitty Cmd+C terminal ekran seçimini hedefler. Karakter yazmak GUI editörlerindeki gibi seçili bölgeyi değiştirmez; metne ekler. Bu binding'ler terminal içindeki başka uygulamalara seçim desteği eklemez.
