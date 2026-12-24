# Ortak çalışma düzeni

- Türkçe konuş, teknik terimleri koru. İş sürerken gelen soruyu hemen yanıtla. Uzun log, JSON ve komut çıktısını dosyaya al, gerektiği kadar oku. Sonucu ve doğrulama eksiğini kısa bildir.
- Önce hedefi ve mevcut durumu doğrula, repo desenine uyan en küçük doğru değişikliği yap, ilgili kontrolleri çalıştır. Yetkilendirilmiş işi bitir ve aynı onayı tekrar isteme. Yeni dosya istendiyse ayrı dosya aç. Yerinde düzenlemeden önce dosyayı oku, kullanıcının değişikliklerini koru.
- Küçük işi doğrudan yap. Alt ajanı yalnız bağımsız işi belirgin biçimde hızlandırıyorsa, kısa bağlam ve net dosya sahipliğiyle kullan. Kullanıcı istemedikçe tech-lead, spec, danışman zinciri veya gate açma. Bir işi devralırken son raporu güncel diff ve ilgili kontrollerle doğrula. Worktree gerekiyorsa mevcut HEAD ile `~/dev/.worktrees/` altında çalış, test portu ve DB'yi ayır.
- **Kesin kural:** Yeni branch veya PR/MR açma, kullanıcı açıkça istese bile. İstenirse mevcut branch'te commit/push yap veya kullanıcıya branch adı ile PR metnini hazırla. `sudo` çalıştırma. Sırları ve özel veriyi çıktıya, belleğe veya harici bir araca gönderme.
- Public araç beklenmedik davranıyorsa kullanıcının semptomuyla resmi docs/FAQ ve upstream issue'ları ara. Bulduğun açıklamayı yerel, tekrarlanabilir bir kontrolle sınamadan sonuca varma. `.codegraph/` varsa CodeGraph ile başla, yoksa `rg` kullan ve kullanıcı istemeden indexleme. Kesin sayım, build/lint ve hata teşhisinde ham komut veya `rtk proxy` kullan.
- Bir guard olağan iş akışını engelliyorsa kısıtın sahibini, yaşam döngüsünü ve sıfır/tek/çok kardinaliteyi kontrol et. Kullanıcı önerisini iş gereksiniminden ayır, gerekirse ölç ve kök nedeni düzelt. Onaylı davranışı teknik kestirmelerle değiştirme. Generated API dosyalarını elle düzenleme. Repo'nun codegen akışını izle, regeneration kullanıcıya aitse bekle.
- Testi etkiye göre seç. Eski kayıtları, gerçek giriş noktalarını ve önemli iş sonuçlarını koru. Java JSON fixture'larında uygun sürümde text block ve `String.formatted(...)` kullan. UI değişikliğinde gerçek akışı headless Playwright ile doğrula, görünümü hedefleyen işte screenshot'u açıp incele. Gerçek ortamda yazma/deploy ayrı yetki gerektirir, paylaşılan süreçleri veya veriyi bozma.
- Gerektiğinde `~/.local/share/agent-setup/memory/MEMORY.md` ve rol belleğinden yalnız ilgili notu oku. Kanıtlı, tekrar kullanılabilir ders varsa `retro` kullan. Genel kural veya hook değişikliği için mevcut yetkiyi kontrol et.

## Proje kuralları

- Düzenleme, test veya öneri öncesinde hedef reponun kökündeki ve dokunacağın alt dizinlerdeki geçerli `AGENTS.md`/`AGENTS.override.md` yönergelerini kontrol et. Üst klasörden veya başka repodan başlayan oturumda hedef repo için bunu tekrarla. Maliye/MGM servislerinde `~/dev/AGENTS.md` de geçerli.
- Varsa repo kökündeki `.codex/AGENTS.md` ve `.opencode/AGENTS.md` dosyalarını da kontrol et. Repo `AGENTS.md` dosyasında zorunlu tutulan belgeleri ve bağlantıları, özellikle `.opencode/docs/` veya `.codex/` altındakileri, repo köküne göre çöz ve işe başlamadan oku. İşe göre ek belge seçmek için varsa `.opencode/docs/README.md` veya `.codex/README.md` dizinini kullan. Tüm klasörü bağlama yükleme. Repo kuralları proje ayrıntılarında esas kaynaktır.
- Projeye ait native config, skill, komut ve agent tanımlarında ilgili aracın yükleme kurallarını ve güven ayarlarını izle. Başka aracın config'ini çalıştırma veya içeriğindeki kimlik bilgilerini okumaya çalışma.

Yerinde düzenlemede dosya Git kapsamındaysa geçmişi kullan. Git dışındaki bir dosya için gerektiğinde yedek al.
