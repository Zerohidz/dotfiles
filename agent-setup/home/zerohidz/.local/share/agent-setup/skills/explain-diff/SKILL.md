---
name: explain-diff
description: Bir issue veya Git değişikliğini somut bir örnek, önce/sonra ekran görüntüleri, etkileşimli akış diyagramı ve açıklamalı Git diff ile anlatan HTML artifact hazırlar.
---

# Diff ve iş akışı anlatımı

Raporu issue’yu ilk kez okuyan kişiye yaz. Açıklamaları doğal Türkçeyle yaz, yerleşik teknik terimleri İngilizce kullan ve UI’daki etiketleri aynen aktar. Girişte metnin ritmi, görsel kanıt ve diyagram için [MGM-66603 örneğine](references/degisiklik-raporu-ornek.md) bak.

## Kaynağı doğrula

- Issue kapsamını, repo kurallarını ve gerçek giriş noktasını oku. Base ref verildiyse onu kullan. Açık bir Git karşılaştırması yoksa işe ait staged, unstaged ve yeni dosyaları al. Diff’in iki tarafını giriş noktasından iş sonucuna kadar takip et.
- İstemcinin kaç HTTP isteği attığını, sunucunun bu istek içinde hangi kaynakları hangi sırayla okuduğunu ve sonucu nasıl ürettiğini koddan doğrula. Yetki, oturum, veri sorgusu ve UI kararını kendi adımlarında göster.
- Üretimde gözlenen arızayı, kaynak kodda mümkün olduğu görülen nedenleri ve yerel testte kontrollü tetiklenen koşulu kendi kanıtıyla anlat. Örneğin süre aşımı şüphesinde varsayılan süreyi, süreyi yenileyen işlemleri ve eşzamanlı silme yolunu kontrol et. Varsayılan süreyi canlı ayar gibi sunma.
- Oturum veya yetkiyle ilgili bir hatada aynı isteği uçtan uca izle. Yetkinin nerede beslendiğini, kimlik bilgisinin hangi bağlamdan geldiğini ve seçili iş verisinin nerede saklandığını göster. Başarılı okuma süreyi yeniliyorsa hangi kaydın süresinin yenilendiğini ve sonraki adımda eksik veriyi hangi somut olayın açıklayabileceğini koddan doğrula. Yeni bir isteğin yetkide kesilmesi ile yetkiyi geçmiş isteğin işlem sırasında hata vermesini ayır. Etki yalnızca log olarak anlatılıyorsa bunu ilgili stack trace, HTTP yanıtı ve UI gözlemiyle doğrula. Eksik kanıtı açıkça belirt.
- API sonucu ile arayüzün buna verdiği tepkiyi ayrı doğrula. Farklı nedenler aynı yanıtı üretiyorsa arayüzün bunları ayırt edip edemediğini ve yeniden deneyip denemediğini koddan kontrol et.

## Giriş ve görsel anlatım

- Girişi kısa cümlelere böl. Önce proje ve ekranı, ardından görünümü tetikleyen eylemi ve kullanıcının gördüğü sonucu anlat. Örnek sıra: sayfa açılır → veriler kontrol edilir → hangi kayıtların listelendiği belirlenir → liste doluysa pencere açılır.
- Girişte aynı kayıt ve koşullarla alınan **Önce** ve **Sonra** tam sayfa ekran görüntülerini kullan. Masaüstünde metnin sağına, mobilde girişin altına yerleştir. Değişen alanı görüntünün içinde ok veya kutuyla işaretle. Önizlemeyi tıklayınca tam görüntüyü aç. Görsel yoksa hangi davranışın kaynak koddan doğrulandığını söyle.
- Mekanizmayı ayrı paragrafta anlat. İstemci isteğinin sayısını, endpoint’i ve karar için okunan alanı belirt. Alan bir kayıt alanıysa ait olduğu kaydı yaz. UI’da görünen alanın tam etiketini ve değerini ayrıca ver. Kararı aynı örnekle açıkla. Yalnızca uygulamanın akışını değiştiren teknik ayrıntıları girişe al.
- İstisna veya incelerken bulunan bir sorun için kısa bir başlık kullan. Önemli istisnayı turuncu ve anlamlı bir simgeyle işaretle. Ne zaman görüldüğünü ve güncellemeden sonra ekranda hangi değerin kalacağını yaz. İstisnayı başlıkta, paragrafta ve test özetinde aynı cümlelerle tekrarlama.
- Başlığın sağında değişen sonucu küçük, işe özgü bir SVG ile göster. Dar ekranda görsel metnin altına düşsün. Sakin zemin, sade tipografi ve seyrek vurgu kullan. Bir simgeyi yalnız taşıdığı bilgiyle ilişkilendir.
- İş nesnelerini açıklarken her kaydın neyi tuttuğunu ve hangi kayıtla, hangi iş kuralıyla birleştiğini aynı örnek üzerinden anlat. ER diyagramında tablo, PK/FK ve kardinaliteyi kod veya şemadan doğrula.

## Ekran kanıtı

- Ekranı anlatırken proje, sayfa, tetikleyici ve endpoint’i birlikte ver. Benzer adlı ayrı bir ekran açıklamayı gerektiriyorsa açılır karşılaştırmaya al.
- Bilinen ekrandan screenshot almak ve işaretlemek için [capture-ui](../capture-ui/SKILL.md) kullan. Kullanıcı kapsamlı UI doğrulaması isterse veya uygulamayı değiştiriyorsan ilgili testi ayrıca çalıştır. Yerel fixture ile alınan görseli Prod görüntüsü gibi sunma.
- Her senaryo düğmesi, o senaryonun ve seçili sürümün kanıtını diyagramın altında göstersin. Girişte zaten kullanılan görüntüyü buradan açılabilir yap ve aynı varlığı yeniden kullan. Görüntülerde değer aynıysa hangi iş kuralının çalıştığını senaryo açıklamasında belirt. Kanıtı olmayan sürüm veya senaryo için bunu doğrudan yaz.
- Senaryo görüntüsünü açıklamanın altında panel genişliğinde göster. Önemli alan, özellikle pencere başlığı ve hata metni, görüntüyü ayrıca açmadan okunabilsin. Dar ekranda önemli bölgeye odaklan ve tıklanınca tam ekran görüntüsünü aç.
- Önceki kodda hata anlatılıyorsa mümkün olduğunda o sürümü de aynı koşulda çalıştır. Hata penceresini veya sayfanın görünür kalan bölümünü göster. Kontrollü test girdisini ve testin kapsamadığı ortam davranışını belirt. Kullanıcıdan gelen referans görüntüsünün kaynağını koru. UI çalıştırılamadıysa doğrulanan kapsamı metinde belirt.
- Kanıt türlerini ayır. Unit testini anlatırken neyi girdi olarak verdiğini ve hangi sonucu doğruladığını belirt. Tarayıcı açmayan bir testin ekran görüntüsü varmış gibi anlatma. Ekran görüntüsünün hangi fixture ve hangi UI davranışına ait olduğunu caption’da yaz.

## Akış ve kod paneli

- Girişte veya ana diyagramda açıklanan akışı ikinci bir bölümde tekrarlama. Akış için metin kartlarını oklarla dizmek yerine katılımcıları, dallanmayı ve taşınan bilgiyi anlamlı sembollerle gösteren sıra veya akış diyagramı çiz.
- Akışı **başlangıç durumu → işlem → gözlem** sırasına koy. Her oka taşıdığı bilgi veya yaptığı işlemle ilgili bir simge ve kısa metin ekle. Kullanıcının gördüğü sonucu değiştiren adımları yeşille vurgula. Hata veya istisna kararını gerekiyorsa turuncuyla vurgula. Yetki kontrolü gibi destek adımlarını, değişikliğin konusu olmadıklarında, daha sakin göster. Masaüstünde diyagram genişliğini sınırla ve ortala. Mobilde etiketleri okunur tut.
- Senaryoları doğrudan seçilen düğmelerle sun. Birden çok senaryo varsa **Sonraki senaryo** düğmesi ekle. Senaryo veya sürüm değiştiğinde akış hareketsiz kalsın. Animasyon yalnız **Oynat** ile başlasın. Duraklatma, adım adım ilerleme ve azaltılmış hareket desteği sağla.
- Gerçek diff’i kopyalanabilir yap. Git diff panelinin tamamında istisnasız JetBrains Dark temasını kullan. Arka plan, toolbar, dosya ağacı, sözdizimi renkleri ve eklenen veya silinen satırlar bu temayla uyumlu olsun. Satır numarası sütununda açık renk arka plan bırakma. Satır numaralarını koyu zemin üstünde okunur, düşük vurgulu bir renkle göster. Yan yana, birleşik, tam ekran ve mobil görünümler de JetBrains Dark kullanır. Raporun geri kalanı kendi temasını koruyabilir. Yan yana görünümü varsayılan aç. Yan yana ve Birleşik modlarını klavyeyle de çalışabilen tek bir segmentli seçim kontrolünde sun. Yan yana görünümde silinen satırlar solda, eklenenler sağda, ortak bağlam iki tarafta görünsün.
- Birden çok dosyada masaüstünde solda tek diff paneli, sağda klasörlü dosya ağacı kullan. Ağaçta seviye başına dört karakter girinti ver. Dosya adlarını ince bir çerçeve veya belirgin bir arka planla ayır. Bu işareti klasör adlarına uygulama. Seçili dosya da görünür biçimde farklı olsun. Dosya seçimi diff’i güncellesin. Paneller ayrı kayabilsin. Masaüstünde dosya ağacının başlangıç genişliğini dosya adları ve girintiye göre hesapla. Diff’e yer bırakacak piksel ve ekran oranı üst sınırları koy, sığmayan adları satıra böl. Geniş ekranda ağaç genişliği, iki panel arasındaki ayraç fareyle sürüklenerek veya ok tuşlarıyla ayarlanabilsin. Dar ekranda ağaç yukarı çıksın. Diff metni için yazı boyutunu büyütme ve küçültme kontrolleri ekle. Tam ekran düğmesini araç çubuğunun en sağına koy. Düğmede simge ve metni birlikte kullan.
- Kritik satırların yanında açılır notla kodun akıştaki görevini ve örnek senaryodaki sonucunu açıkla.

## Teknik kararlar ve PR haritası

- Teknik kararı kısa maddelerle anlat. Her madde bir koşulu, işi yapan entity’yi ve ekrandaki sonucu taşısın. Entity adlarına aynı rapor boyunca tutarlı, birbirinden ayrılan renkler ver. Yeni bir terim kullanırsan örnekteki rolünü hemen açıkla. Field ve query parameter adlarını kod biçiminde, UI etiketlerini ekrandaki gibi göster.
- Birden çok PR varsa repo başına kesintisiz `başlangıç branch’i → iş branch’i → PR hedefi` haritası çiz. İş branch’i kutusunda yalnız branch adını göster. Başlangıç gerçekten ortak bir ata commit’iyse hash’i “Ortak ata commit’i” kutusunda göster ve hangi hedef branch’lerin geçmişinde yer aldığını aynı kutuda listele. Ortak iş branch’ini tek düğümde göster, hedef oklarını oradan ayır. Her hedef okuna tıklanabilir PR numarasını ve varsa taslak durumunu koy. Hedefler arası farkı, conflict’i veya eksik doğrulamayı ilgili rotada tek cümleyle belirt. Kaynak branch, hedef ve durum bilgilerini Bitbucket ve Git ile doğrula.

## Doğrula ve teslim et

- Tek başına açılan HTML üret. Kullanıcının seçtiği yerde veya çalışma alanının artifact dizininde sakla.
- Masaüstünde ve dar ekranda girişin ve senaryo görsellerinin ekran görüntüsünü alıp incele. Senaryo veya sürüm değiştiğinde animasyonun beklediğini doğrula. Artifact’ta bulunan kontrolleri tarayıcıda dene: sonraki senaryo, görseli büyütme, dosya seçimi, varsayılan yan yana diff ve birleşik görünüm, ağaç genişliği, yazı boyutu, satır notu, kopyalama ve tam ekran. Diyagramdaki her okta simge bulunduğunu, senaryo düğmelerinin kendi görselini açtığını ve diff panelinin tüm görünümlerde JetBrains Dark kaldığını kontrol et. Ekran görüntüsünde satır numarası sütununa, dosya çerçevelerine ve en sağdaki Tam ekran düğmesine ayrıca bak.
- Yerel HTTP üzerinden sunabiliyorsan uzantısız adresin HTTP 200 döndüğünü başka bir komut oturumundan doğrula ve tıklanabilir bağlantı ver.

## Maliye çalışma alanı (varsa)

- Varsa güncel kişisel tercihler için `~/.local/share/agent-setup/memory/artifact-rapor-tercihi.md` notunu oku. Entity açıklaması gerektiğinde `~/dev/docs/maliye/artifacts/maliye-domain-atlas.html` üslubunu örnek al.
- Maliye workspace’inde artifact’ı `docs/maliye/artifacts/` altında tut. `npx serve` ile loopback üzerinde sun. Önce 4321’i dene. Başka dizini sunuyorsa mevcut süreci koruyup boş porta geç. Diğer repolarda kullanıcının veya projenin artifact konumunu izle.
