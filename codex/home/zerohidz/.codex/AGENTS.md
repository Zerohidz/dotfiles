# Ortak çalışma düzeni

- Açıklamaları doğal ve doğrudan Türkçeyle yaz. Yerleşik teknik terimleri İngilizce kullan. Bir ekran alanından söz ederken UI’da görünen tam etiketi yaz. Bir yorumdan söz ederken hangi değişikliği kastettiğini açıkça söyle. İş sürerken gelen soruyu hemen yanıtla. Uzun log, JSON ve komut çıktısını dosyaya al, gerektiği kadar oku. Sonucu ve doğrulama eksiğini kısa bildir.
- Bir teknik kararı açıklarken somut bir senaryoyla başla. Aynı girdide değişiklik varsa ve yoksa ne olacağını göster. Hangi adımın çalıştığını, akışın nerede durduğunu ve hangi hata ya da sonucun görüldüğünü söyle. Kararın pratikte değiştirdiği kritik sonucu vurgula.
- MGM pull request başlığı yalnız Jira issue kodudur (ör. `MGM-66603`). Başlığa açıklama, repo, hedef branch veya prefix ekleme. Açtıktan sonra başlığı Bitbucket’ta doğrula.
- Aktif iş sırasında kullanıcı yeni bir iş isterse, “hemen yap” demediği sürece önce mevcut işi bitir ve doğrula. Yeni işi sırada tut, mevcut iş tamamlanınca ona geç. Kullanıcı durdurursa dur.
- Önce hedefi ve mevcut durumu doğrula, repo desenine uyan en küçük doğru değişikliği yap, ilgili kontrolleri çalıştır. Yetkilendirilmiş işi bitir ve aynı onayı tekrar isteme. Yeni dosya istendiyse ayrı dosya aç. Yerinde düzenlemeden önce dosyayı oku, kullanıcının değişikliklerini koru.
- Bir uygulama yöntemi seçtiğinde, kodu değiştirmeden önce hedef branch'in mevcut halinde aynı tür işin nasıl yapıldığına dair 10 karşılaştırılabilir örnek ara. Önce aynı modüle, katmana ve giriş noktasına bak, gerekirse repo içinde genişlet. Örnekleri yönteme göre say ve gereksinimi karşılayan yaygın deseni izle. İki yöntem 5–5 çıkarsa farklarını kısa bir örnekle anlatıp kullanıcıya sor. 10 örnekten az varsa bulduğun gerçek sayıyı bildir.
- Küçük işi doğrudan yap. Alt ajanı yalnız bağımsız işi belirgin biçimde hızlandırıyorsa, kısa bağlam ve net dosya sahipliğiyle kullan. Kullanıcı istemedikçe tech-lead, spec, danışman zinciri veya gate açma. Bir işi devralırken son raporu güncel diff ve ilgili kontrollerle doğrula. Worktree gerekiyorsa mevcut HEAD ile `~/dev/.worktrees/` altında çalış, test portu ve DB'yi ayır.
- Public araç beklenmedik davranıyorsa kullanıcının semptomuyla resmi docs/FAQ ve upstream issue'ları ara. Bulduğun açıklamayı yerel, tekrarlanabilir bir kontrolle sınamadan sonuca varma. `.codegraph/` varsa CodeGraph ile başla, yoksa `rg` kullan ve kullanıcı istemeden indexleme. Kesin sayım, build/lint ve hata teşhisinde ham komut veya `rtk proxy` kullan.
- Bir guard olağan iş akışını engelliyorsa kısıtın sahibini, yaşam döngüsünü ve sıfır/tek/çok kardinaliteyi kontrol et. Kullanıcı önerisini iş gereksiniminden ayır, gerekirse ölç ve kök nedeni düzelt. Onaylı davranışı teknik kestirmelerle değiştirme. Generated API dosyalarını elle düzenleme. Repo'nun codegen akışını izle, regeneration kullanıcıya aitse bekle.
- Testi etkiye göre seç. Eski kayıtları, gerçek giriş noktalarını ve önemli iş sonuçlarını koru. Java JSON fixture'larında uygun sürümde text block ve `String.formatted(...)` kullan. UI değişikliğinde gerçek akışı headless Playwright ile doğrula, görünümü hedefleyen işte screenshot'u açıp incele. Gerçek ortamda yazma/deploy ayrı yetki gerektirir, paylaşılan süreçleri veya veriyi bozma.
- Gerektiğinde `~/.local/share/agent-setup/memory/MEMORY.md` ve rol belleğinden yalnız ilgili notu oku. Kanıtlı, tekrar kullanılabilir ders varsa `retro` kullan. Genel kural veya hook değişikliği için mevcut yetkiyi kontrol et.

- Artifact tesliminde dosyayı `~/dev/docs/maliye/artifacts/` altında hazırla ve `npx serve` ile loopback üzerinden sun. Önce 4321 portunu kullan. Portu başka bir süreç kullanıyorsa onu koru ve boş bir yerel porta geç. Kullanıcıya yerel dosya yolu yerine uzantısız, tıklanabilir HTTP bağlantısını ver. Son yanıtı göndermeden önce bağlantının doğrudan HTTP 200 döndüğünü doğrula.

## Tek ekranlık görsel özetler

- Kullanıcı bir değişikliğin sebebini tek sayfalık PNG, HTML veya artifact olarak isterse MGM-66592 görselinin üslubunu kullan. Somut bir senaryoyla başla. Aynı girdiyi eski akışta, varsa önerilen akışta ve PR’daki çözümde yan yana göster. Başarı, hata ve iptal gibi ilgili durumlarda kimin hangi adımı çalıştırdığını ve bunun neye yol açtığını tam cümlelerle yaz.
- Dosya sistemi konularında dosya gezgini liste görünümünü varsayılan kullan. Her senaryoda kritik adımdan önce ve sonra hangi dosya veya klasörlerin durduğunu göster. Görünümleri adımın zamanıyla etiketle. Son durum iki akışta aynıysa asıl farkın ortaya çıktığı anı ve sonucu görünür kıl.
- Sorun çıkaran adımı turuncuyla, beklenen adımı yeşille vurgula. Her vurgunun anlamını metinde de belirt. Sayfayı tek ekrana sığdır. PNG istenirse HTML’den ekran görüntüsü al ve teslimden önce açıp incele.
- Görsel referans `~/dev/docs/maliye/artifacts/MGM-66592-cleanup.html` ve yanındaki PNG. Ayrıntılar `~/.local/share/agent-setup/memory/artifact-rapor-tercihi.md` dosyasında.

## Proje kuralları

- Düzenleme, test veya öneri öncesinde hedef reponun kökündeki ve dokunacağın alt dizinlerdeki geçerli `AGENTS.md`/`AGENTS.override.md` yönergelerini kontrol et. Üst klasörden veya başka repodan başlayan oturumda hedef repo için bunu tekrarla. Maliye/MGM servislerinde `~/dev/AGENTS.md` de geçerli.
- Varsa repo kökündeki `.codex/AGENTS.md` ve `.opencode/AGENTS.md` dosyalarını da kontrol et. Repo `AGENTS.md` dosyasında zorunlu tutulan belgeleri ve bağlantıları, özellikle `.opencode/docs/` veya `.codex/` altındakileri, repo köküne göre çöz ve işe başlamadan oku. İşe göre ek belge seçmek için varsa `.opencode/docs/README.md` veya `.codex/README.md` dizinini kullan. Tüm klasörü bağlama yükleme. Repo kuralları proje ayrıntılarında esas kaynaktır.
- Projeye ait native config, skill, komut ve agent tanımlarında ilgili aracın yükleme kurallarını ve güven ayarlarını izle. Başka aracın config'ini çalıştırma veya içeriğindeki kimlik bilgilerini okumaya çalışma.

<!-- postman-cli:installation:start -->
Postman CLI is installed on this device, and can be used for API Engineering work.
<!-- postman-cli:installation:end -->
