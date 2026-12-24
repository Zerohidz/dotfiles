---
name: micro-world
description: "Gerçek kod mantığına dayanan, parametreleri değiştirilebilir ve adım adım izlenebilir HTML görselleştirme üretir."
---

# micro-world

Seymour Papert'ın "Mathland" fikrinden ilham: bir kavramı öğrenmenin en iyi yolu içinde yaşamaktır. Bu skill, kod incelemesi yerine kullanıcının doğrudan etkileşime girebileceği küçük bir dünya üretir — Geoffrey Litt'in Prolog interpreter debugger'ı (adım adım stack/rule izleme) veya framework migration "command center"ı (adım adım dosya ağacı + canlı önizleme) gibi.

Bu bir template değil, bir yöntemdir — her mekanizma farklı görselleştirme ister. Reçete uygulama, düşün.

## Adımlar

1. **Sor:** Hangi mekanizma/akış/mantık kafa karıştırıyor? Hangi soruya cevap arıyor kullanıcı ("bu ne zaman tetiklenir", "bu state nasıl değişiyor", "bu algoritma hangi sırayla çalışıyor")? Net değilse mevcut soru aracı ile netleştir.

2. **İlgili kodu oku, çekirdek mantığı çıkar.** Gerçek fonksiyon/algoritma/state geçişlerini anla — mockup değil, gerçek kural setini JS'e taşıyacaksın.

3. **Görselleştirme biçimine karar ver** (mekanizmaya göre):
   - Sıralı adımlar/algoritma → step-through: ileri/geri butonları, her adımda değişen state gösterimi.
   - State machine → tıklanabilir durum diyagramı, geçişler vurgulanır.
   - Veri dönüşümü/pipeline → girdi-çıktı canlı önizleme, kullanıcı girdiyi değiştirir.
   - Zamanlama/sıralama sorunları (race condition, event order) → zaman çizelgesi, scrub edilebilir.
   Bunlar örnek, mekanizmaya uymuyorsa kendi biçimini bul.

4. **Mevcut görselleştirme skill'i varsa kullan**, self-contained HTML + inline JS yaz (gerçek mantığı JS'e birebir taşı, sahte/rastgele veri kullanma). Favicon: 🧩.

5. Mevcut inline görselleştirme aracıyla sun; yoksa HTML dosyasını yazıp dosya linkini ver. Kullanıcıya neyi keşfetmesini önerdiğini kısaca söyle (örn: "X parametresini değiştirip Y'nin nasıl tepki verdiğine bak").

## Sınırlar

- Kod review/hata avlama değildir.
- Görselleştirme gerçek kod mantığını yansıtmalı — hayali/basitleştirilmiş davranış gösterme, yanıltıcı olur.
