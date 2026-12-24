---
name: test-ui
description: UI değişikliğini tamamlamadan önce kod/domain keşfi ve headless Playwright ile canlı akış, network ve görsel kabul kriterlerini doğrular.
---

# UI doğrulama
UI/front-end değişikliğinde "bitti" demeden önce iki fazı çalıştır. Faz 1 atlanmaz.

## Faz 1 — Kod ve iş kuralı keşfi
1. Repo AGENTS.md ve zorunlu domain/geliştirme belgelerini oku; `git status`, staged/unstaged diff ve yalnız ilgili commit farklarını incele. Kullanıcının mevcut değişikliklerini ayırt et.
2. Route dosyalarını repo stack'inden bul (Ember router, Next.js app/pages, React routes vb.). Sabit routes.ts/3000 portu varsayma; uygulama URL'sini config/başlatma çıktısından doğrula.
3. Değişen UI, API handler/query/DTO ve ilgili producer/consumer akışlarını izle.
4. Bir keşif raporu üret: feature, startPages, businessRules, riskAreas, expectedApiFields[{endpoint,field,expectedBehavior}], domainContext.
5. Create, update, copy/duplicate, downstream etkiler, eski kayıtlar, null/boş/sıfır/duplicate, yetki ve ilişki fetch'lerini düşün. İş kuralını kanıtsız uydurma.

## Faz 2 — Canlı uygulama
Headless Playwright MCP ile keşif raporundaki sayfalardan başla. Varsayılan olarak iki fazı aynı oturumda yürüt. Alt ajanı yalnız somut ve bağımsız kontrol için kullan.
Test/development ortamını repo komutlarıyla çalıştır; prod/gerçek veride mutasyon için ayrıca yetki gerekir. Login yoksa test hesabını bilmeden tahmin etme.
- İlgili buton, tab, dropdown, modal/drawer ve linkleri gez; liste için mümkünse ilk/orta/son üç kaydı incele.
- Create/edit/copy ve guard durumlarını test fixture'larıyla dene; test kayıtlarını temizle.
- Anlamlı değer beklenen yerde boş/null/undefined/0 görünüyorsa ilgili network response'u ve field'ı kontrol et; 2xx başarı kanıtı değildir.
- Görsel kriter için computed background/opacity/visibility ve boyutları ölç; screenshot al, kendin açıp incele. DOM'da bulunması görünürlük kanıtı değildir.
- Console ve network hatalarını, servis edilen bundle'ın kendi değişikliğini içerdiğini kontrol et.
- İlgili kabul akışlarını ve doğrulanamayan kapsamı raporla.

## Sonuç
Her bug için beklenen iş davranışı, gözlenen durum, endpoint/field ve görsel kanıt, önem derecesi; denenen akışlar ve doğrulanmayan kriterleri yaz. Spec kanıt sütunlarını doldur. Ortam çalışmıyorsa "test-ui çalıştırılamadı: <sebep>; <kriterler> DOĞRULANMADI" de; sessiz atlama.
Stil/metin değişikliğinde de en kısa ilgili canlı akışı ve ekran görüntüsünü kontrol et.
