# Spec — Kitty Ctrl+N Neovim geçişi

> Durum: DOĞRULANDI
> Tarih: 2026-10-20 · Onaylayan: kullanıcı · Branch: mevcut çalışma kopyaları

## 1. İş gereksinimi

Normal Kitty terminalinde Ctrl+N mevcut terminal içeriğini Neovim overlay içinde açar ve q geri döndürür. Neovim veya Neovide ToggleTerm içindeyken Ctrl+N mevcut Neovim terminal mapping'ine ulaşmalıdır.

## 2. Kapsam dışı

- Mevcut ToggleTerm mapping'lerini, scrollback script'ini veya Neovide ayarlarını değiştirmek.
- SIGKILL sonrasında marker temizleme garantisi, shell prompt hook'ları ve yeni güvenlik/remote-control ayarları.

## 3. Seçilen tasarım

Kitty'nin resmi conditional mapping özelliği kullanılır. Terminal Neovim lifecycle event'lerinde OSC 1337 user variable `in_editor` ayarlanır veya temizlenir. Kitty bu değişken varken Ctrl+N olayını terminal uygulamasına aktarır. Neovide ve headless Neovim terminal marker'ı göndermez.

| Alternatif | Neden reddedildi |
|---|---|
| Foreground process adını izlemek | ToggleTerm child process'lerinde editor sahipliğini güvenilir biçimde temsil etmez. |
| Shell bazlı Ctrl+N binding | Kitty'nin global mapping'ini önleyemez; shell bağımlılığı ekler. |

## 4. Bağlayıcı teknik kararlar

| # | Karar | Gerekçe | Nerede uygulanacak |
|---|---|---|---|
| D1 | Global overlay mapping korunur; ardından `map --when-focus-on var:in_editor ctrl+n` eklenir. | Boş action Kitty'nin resmi pass-through davranışıdır. | Kitty kitty.conf |
| D2 | VimEnter/VimResume/UIEnter marker ayarlar, VimLeavePre/VimSuspend temizler. | Normal çıkış ve suspend/resume lifecycle korunur. | config/kitty_keys.lua |
| D3 | Yalnız `nvim-tui` adlı UI bulunan, Neovide olmayan süreç OSC gönderir. | GUI/headless çıktısına terminal kontrol dizisi yazılmaz. | config/kitty_keys.lua |
| D4 | `nvim_ui_send` varsa kullanılır; aksi halde stdout write + flush kullanılır. | Neovim resmi Kitty örneği ve sürüm uyumu. | config/kitty_keys.lua |
| D5 | Modül lazy bootstrap öncesi yüklenir; keymaps.lua değiştirilmez. | Mevcut terminal mapping'leri korunur. | init.lua |

## 5. Kabul kriterleri

| # | Given / When / Then | Nasıl doğrulanır | Kanıt |
|---|---|---|---|
| AC1 | Given normal Kitty shell, when Ctrl+N basılır, then mevcut içerik overlay Neovim'de açılır ve q ile shell'e dönülür. | Config resolver + izole canlı Kitty overlay | PASS: Config resolver global launch seçimini doğruladı; source window 106 `CTRL_N_SCROLLBACK_FIXTURE` çıktısı overlay 108 get-text sonucunda bulundu; q overlay'i kaldırıp shell'i korudu. Fiziksel shortcut simülasyonu yapılmadı. |
| AC2 | Given Kitty Neovim ToggleTerm, when Ctrl+N basılır, then mevcut terminal mapping çalışır ve Kitty overlay açılmaz. | Config resolver + izole canlı Kitty tab + remote marker/mode | PASS: Tab 105 marker=1; ToggleTerm mode t/buftype terminal iken remote send-key ctrl+n sonrası mode n/buftype terminal, b:term_cursor_line=1 ve vcol=1. Resolver marker varken pass-through seçimini doğruladı. |
| AC3 | Given Neovim normal exit, when shell'e dönülür, then marker temizlenir ve Ctrl+N overlay tekrar çalışır. | İzole canlı Kitty overlay çıkışı + resolver | PASS: Overlay Neovim q ile kapandı; source shell açık kaldı ve marker boş. Marker boşken resolver global overlay action'ını seçiyor. |
| AC4 | Given terminal Neovim, when suspend/resume olur, then marker sırasıyla temizlenir ve yeniden ayarlanır. | Lifecycle callback testi + canlı marker | PASS: Tab 105 üzerinde VimSuspend autocmd marker'ı boşalttı; VimResume tekrar 1 yaptı. Gerçek OS suspend yerine lifecycle autocmd tetiklendi. |
| AC5 | Given Neovide veya headless Neovim, when lifecycle event'leri olur, then OSC marker gönderilmez ve mevcut mapping korunur. | Guard testi + mevcut mapping incelemesi | PASS: Headless/GUI/Neovide mock guard testleri hiçbir OSC göndermedi; keymaps.lua değiştirilmedi. Neovide uygulamasında fiziksel tuş testi yapılmadı. |

## 6. Edge case'ler

| Durum | Beklenen davranış |
|---|---|
| UI yok/headless | Marker gönderilmez. |
| Neovide | Marker gönderilmez. |
| TUI yeniden bağlanır | UIEnter marker'ı yeniden ayarlar. |
| İç içe Neovim | Child OSC parent terminal parser'ında kalır; ek TermClose hook'u gerekmez. |
| SIGKILL | Lifecycle çalışmayabilir; garanti kapsam dışı. |

## 7. Etkilenen dosyalar

| Dosya | Ne değişiyor |
|---|---|
| ~/.dotfiles/kitty/home/zerohidz/.config/kitty/kitty.conf | Conditional mapping |
| ~/.config/nvim/init.lua | Tek erken require |
| ~/.config/nvim/lua/config/kitty_keys.lua | Yeni lifecycle modülü |
| ~/.dotfiles/docs/specs/kitty-neovim-ctrl-n.md | Sözleşme ve QA kanıtları |

## 8. Riskler

| Risk | Etki | Azaltma |
|---|---|---|
| Marker exit sırasında temizlenmez | Shell Ctrl+N overlay açmayabilir. | VimLeavePre + canlı exit testi |
| Headless/GUI stdout kirlenir | Kontrol dizisi sızar. | Resmi nvim-tui channel detection + Neovide guard |

## 9. Danışman notları

- red-team: Nested Neovim OSC parent terminal parser'ında kalır; fazladan terminal hook'u eklenmez. SIGKILL recovery ayrı kapsam.
- domain-expert: Mevcut terminal mapping korunacak; keymaps.lua değişmeyecek.
- senior-architect-advisor: Kitty resmi conditional mapping ve editor user variable yaklaşımı kullanılacak.

## 10. QA sonucu

- Çalıştırılan komutlar ve çıktıları:
  - `nvim --headless -u NONE -l /tmp/kitty-editor-keys-test.lua`: PASS; VimEnter/VimResume/UIEnter set, VimLeavePre/VimSuspend clear, headless/GUI/Neovide guard ve stdout fallback doğrulandı.
  - `kitty +runpy` ile `load_config(...).keyboard_modes[""].keymap`: Ctrl+N için global launch ve `when_focus_on='var:in_editor'` boş action aynı tuşta parse edildi.
  - İzole Kitty tab 105, Neovim RPC `/tmp/kitty-ctrl-n-test.sock`: setup + UIEnter sonrası `in_editor=1`; ToggleTerm Ctrl+N mevcut mapping ve suspend/resume lifecycle doğrulandı.
  - `kitty @ launch --source-window id106 --stdin-source=@screen_scrollback ...scrollback-nvim.sh`: overlay 108 içinde fixture bulundu; q sonrasında overlay kaldırıldı, source shell ve boş marker doğrulandı.
  - Test tab/window 105,106,107,108 temizlendi; son durumda yalnız mevcut kullanıcı window 48 ve marker=1 kaldı. Config reload uygulandı. Mevcut window 48 için marker remote user variable ile etkinleştirildi; kullanıcı buffer'ına input gönderilmedi.
- test-ui sonucu: Skill okundu; iki faz native terminal bağlamına uyarlandı. Kod/config incelemesi ve izole canlı terminal akışı tamamlandı. Web/DOM veya görsel tasarım değişikliği olmadığı için computed style ve screenshot kriteri uygulanmadı.
- Review: code-reviewer ve architect-review engelleyici bulgu bildirmedi.
- Sınırlar: Fiziksel native Ctrl+N simülasyonu yapılmadı; config resolver seçim kanıtı, remote send-key Neovim mapping kanıtı ve remote launch+q overlay kanıtı birlikte kullanıldı. OS suspend yerine lifecycle autocmd çalıştırıldı. Neovide canlı GUI testi yapılmadı; guard mock testiyle doğrulandı. SIGKILL sonrası stale marker kapsam dışı.
- Karşılanmayan kriterler: Yok; doğrulama yöntemlerinin sınırları yukarıda açıklandı.
