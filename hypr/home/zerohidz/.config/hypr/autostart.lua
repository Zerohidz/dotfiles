-- Extra autostart processes.
-- o.launch_on_start("my-service")
o.launch_on_start("uwsm-app -- hyprsunset")
o.launch_on_start("uwsm-app -- solaar --window=hide")

-- Obsidian arkaplanda çalışsın (LiveSync nvim'den yapılan .md değişikliklerini
-- de görüp sync edebilsin), ama görünür pencere olarak önümüze çıkmasın.
-- SUPER + SHIFT + O ile özel workspace'i açıp/kapatarak istendiğinde erişilebilir.
o.window("md.obsidian.Obsidian", { workspace = "special silent" })
o.launch_on_start("uwsm-app -- obsidian")

-- XWayland varsayılan imleci saydam kalırsa Bambu Studio içinde fare kaybolur.
o.launch_on_start(os.getenv("HOME") .. "/.local/bin/restore-xwayland-cursor")
