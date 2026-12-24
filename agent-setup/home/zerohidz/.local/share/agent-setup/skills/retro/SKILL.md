---
name: retro
description: Anlamlı iş sonunda veya kullanıcı retro/session özeti istediğinde olay ve sistem analizi yapar; yalnız kanıtlı dersleri kalıcılaştırır.
---

# Retro

İki katmanlı çalışır. **Katman 2'yi atlamak bu skill'i değersizleştirir.**

| Katman | Sorusu |
|---|---|
| 1 — Olay | Bu session'da ne oldu, ne yanlış gitti, ne öğrendik? |
| 2 — Sistem | Bu yanlışın *sınıfı* nasıl önlenir? Hangi mekanizma eksik olduğu için insan yakalamak zorunda kaldı? |

## Adım 0 — Anlamlı mı?

Kod değişmediyse, sadece soru-cevap olduysa, tek dosyalık trivial düzeltme yapıldıysa:
"Kayda değer bir şey yok" de ve çık. Boş retro gürültüdür.

## Adım 1 — Session'ı çıkar

Mevcut konuşmayı kullan. Derin incelemede yalnız mevcut araçların erişebildiği aynı çalışma alanının son beş oturumunu oku. Codex: read_thread veya ~/.codex/sessions/ altındaki session_meta.cwd eşleşmesi; OpenCode: session export/API. Claude JSONL biçimi varsayma. Erişim yoksa kapsamın yalnız mevcut konuşma olduğunu söyle.


Oturumun gerçek export/mesaj şemasına göre şunları çıkar; Claude alan adlarını Codex/OpenCode'a taşıma:
- Kullanıcı mesajları — asıl sinyal burada
- Başarısız araç çağrıları, hata/exit status ve bunları izleyen düzeltmeler
- Bir assistant mesajından hemen sonra gelen kullanıcı mesajları — düzeltme adayı

`git log --oneline` ve `git diff --stat` ile ne değiştiğine bak.

## Adım 2 — Sinyalleri sınıflandır

9 sinyal tipi ara. Her biri için **alıntı + kanıt** zorunlu; kanıtsız bulgu yazma.

| Sinyal | Ne arıyorsun |
|---|---|
| Düzeltme | Kullanıcı davranışı/çıktıyı düzeltti |
| Onay | Kullanıcı "bu iyi oldu" dedi — tekrarlanmalı |
| Sürtünme | Aynı şey 2+ denemede oturdu |
| Yetenek boşluğu | Kullanıcı elle yaptı, otomatikleşebilirdi |
| Yanlış varsayım | Kod/domain hakkında yanlış varsayımla ilerlendi |
| Atlanan adım | Bir gate/skill/test çalışması gerekirken çalışmadı |
| Geç yakalama | Hata erken yakalanabilecekken geç yakalandı |
| Teknik | İşe yarayan yeni bir yöntem/komut/araç |
| Domain bilgisi | Kodda yazmayan iş kuralı öğrenildi |

## Adım 3 — SİSTEM ANALİZİ (asıl kısım)

Her "geç yakalama" ve "atlanan adım" için şu zinciri kur:

```
Ne oldu:        <somut olay>
Kim yakaladı:   insan / otomasyon
Ne zaman:       <hangi aşamada — ideal olarak hangi aşamada yakalanmalıydı>
Neden geç:      <hangi mekanizma yok / var ama tetiklenmedi / var ama zayıf>
Sınıfı:         <bu tekil bir olay mı, yoksa tekrarlayan bir kalıp mı>
Önerilen mekanizma:
  [ ] AGENTS.md kuralı   — davranış değişikliği yeterliyse
  [ ] Hook               — zorlama gerekiyorsa (model unutabiliyorsa)
  [ ] Skill/agent        — bilgi/prosedür eksikse
  [ ] Spec maddesi       — sözleşme eksikse
  [ ] Test otomasyonu    — doğrulama insan gözüne bağlıysa
```

**Özellikle sor:** "Bunu insan denemesiyle mi fark ettik?" Cevap evet ise, o doğrulamayı
otomatikleştirecek mekanizma bu retro'nun ana çıktısıdır.

Ayrıca değerlendir:
- **yerel paralel ajan araçları kullanıldı mı?** Paralelleştirilebilir iş sırayla mı yapıldı?
- **tech-lead gate'leri çalıştı mı?** Hangi gate atlandı, sonucu ne oldu?
- **test-ui / QA kanıtı var mı?** "Bitti" denen şeyin kanıtı neydi?

## Adım 4 — Config çapraz kontrolü

Bulguları mevcut yapılandırmayla karşılaştır:

Kurulu profil/skill/hook dosyalarını ve ~/.local/share/agent-setup/memory/MEMORY.md indeksini oku. Repo domain rehberini esas al.


Kontrol et:
- Bu kural **zaten** AGENTS.md'de yazıyor ama uygulanmadı mı? → Kural sorunu değil, **zorlama**
  sorunu. Hook'a terfi ettir, kuralı tekrar yazma.
- Aynı dersi anlatan 2+ memory dosyası var mı? → Birleştir.
- Artık geçersiz memory var mı? → Sil.
- AGENTS.md şişmiş mi? Yeni kural eklemeden önce **AGENTS.md'deki mevcut kuralları oku** —
  çakışma varsa kullanıcıya sor, sessizce üstüne ekleme. (Bu kural AGENTS.md'de zaten yazılı.)

## Adım 5 — Uygula (chat'e dump etme)

Retro sessiz çalışır. Bulguları chat'e uzun rapor olarak basma — kullanıcı bunu istemedi,
tam tersini söyledi: analiz arka planda kalsın, chat'e sadece sonuç sızsın.

Risk seviyesine göre ayır:

- **Düşük risk (salt memory yazımı, geriye dönüşü kolay):** onay bekleme, direkt yaz.
  - Kişisel/feedback bellek → `~/.local/share/agent-setup/memory/<isim>.md` + MEMORY.md indeksine tek satır pointer. Domain bilgisi → repo rehberinin gösterdiği mevcut domain belgesi.
    Frontmatter: `name`, `description`, `metadata.type` (user/feedback/project/reference).
    feedback/project tipinde `**Why:**` ve `**How to apply:**` satırları zorunlu.
  - Kanıtsız bulgu yazma (Adım 2/3'teki kanıt zorunluluğu hâlâ geçerli, sadece chat'e
    sunma adımı kalkıyor).
- **Yüksek risk (AGENTS.md kuralı, hook, skill/agent dosyası değişikliği):** bunlar kalıcı
  davranış değiştiriyor ve geri dönüşü zahmetli — onaysız yazma. Tek satırlık öneri olarak sor:
  "Retro: <1 cümle bulgu> → AGENTS.md'ye/hook'a eklemek istersen söyle." Detaylı rapor değil,
  tek satır teklif.

İşin bitince kullanıcıya döneceğin şey **1-3 satırlık bir özet**, rapor değil:
`Retro: <n> memory notu yazıldı (<başlıklar>). <varsa yüksek-risk önerisi tek satır.>`

## Terfi kuralı

Bir kalıp ~3 retro'da tekrar ettiyse: geçici not olmaktan çıkar, kalıcı config'e (AGENTS.md /
hook / skill) terfi eder ve geçici nottan silinir. Config kaynak, not defteri değil.

## Yasaklar

- Kanıtsız bulgu yazma.
- "Genel olarak iyi gitti" gibi içi boş cümle kurma.
- Sadece Katman 1 yapıp bırakma — sistem analizi olmadan retro değersizdir.
- Kullanıcının onaylamadığı değişikliği yazma.
