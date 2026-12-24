---
name: capture-ui
description: Capture and annotate screenshots of a known UI route or state. Use for full-page evidence, before-and-after comparisons, and screenshots for named scenarios.
---

# UI ekran görüntüsü

Verilen ekranı ve senaryoyu doğrudan aç. Bu iş akışında alt ajan başlatma. Ekran görüntüsü almak için kapsamlı test, repo taraması veya yeni test senaryosu başlatma.

1. URL’yi, kullanılacak sürüm veya fixture’ı ve görüntüde görünmesi gereken UI etiketini belirle. Önce ve sonra görsellerinde aynı veri, viewport, tema ve ekran durumunu kullan. Eksik doğrulama varsa etikette belirt. Canlı Prod görüntüsü ile yerel fixture görüntüsünü açıkça adlandır.
2. Web ekranlarında Playwright ile doğrudan ilgili route’u aç. Hedef alanın görünmesini ve beklenen değerini kontrol et. Ekranın oturmasını bekle. Kullanıcı tam sayfa istiyorsa full-page PNG al ve scroll alanındaki hedefin de görüntüye girdiğini kontrol et.
3. Ham görüntüyü koru. Ok veya kutu istendiyse kopyayı işaretle. Kutunun okunacak metni örtmemesi için sınırı alanın biraz dışına çiz. Önceki sorun için turuncu, yeni sonuç için yeşil kullan ve neyin işaretlendiğini caption’da yaz.
4. Görüntüyü açıp ekranın, hedef alanın ve etiketlerin doğru olduğunu kontrol et. Özel verinin gereksiz bölümlerini maskele. Artifact içine koyarken tıklayınca tam görüntüyü aç. Görüntülediğin her senaryoyu kendi caption’ı ve görüntüsüyle ilişkilendir.
