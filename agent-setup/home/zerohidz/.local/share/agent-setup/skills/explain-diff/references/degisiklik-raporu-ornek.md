# Değişiklik raporu örneği

Bu örnek giriş yerleşimini, işaretli ekran görüntülerini, kompakt diyagramı ve Git diff panelini gösterir.

## Giriş

> **Uygulama → Varlık İşlemleri → Varlık İşlem Fişi → E-belge Görüntüle**
>
> Bugün Prod’da kurumlararası bir devretme veya devralma fişini açtığınızda, muhatabın **Kurumsal Kod** alanında `8403` yazıyor. Müşteri bu alanda **Örnek Üniversite Döner Sermaye** adını görmek istiyor.
>
> Varlık API, kurumlararası devretme ve devralmada muhatabın kayıtlı adını aynı belge isteğine ekliyor. XSL, `8403` gibi birinci seviye kodlarda bu adı **Kurumsal Kod Adı** alanında gösteriyor.

İlk paragraf aynı fişte bugün ne görüldüğünü ve müşterinin istediğini anlatır. Sonraki paragraf kararı ve yeni ekran sonucunu verir. Neden kamu idaresi karşılaştırması yapıldığını tek cümleyle anlatmak yeterli: Aynı kamu idaresine bağlı iki farklı kamu birimi arasında yapılan devirde kod ekranda kalır.

## İstisna ve kanıt

Turuncu uyarı simgesiyle **Otomatik ad varsa 8403 ekranda kalır** başlığını kullan. Örnekte `ORNEK_KURUM_KODU_8403`, muhatap kamu birimi kaydının `ad` alanına yazılabilen otomatik bir değerdir. Böyle bir kayıtta güncellemeden sonra da **Kurumsal Kod** alanında `8403` görünür.

API unit testi, bu otomatik adı girdi olarak verir ve HTTP isteğinde `muhatapKurumAdi` query parameter’ının gönderilmediğini doğrular. Önce ve sonra ekran görüntüleri, gerçek kurum adı kayıtlı olan ayrı bir örnek fişten alınır. İkisini aynı kanıt gibi sunma.

## Görseller ve akış

- **Önce:** Aynı VİF’in tam sayfa görüntüsünde turuncu ok ve kutu **Kurumsal Kod › 8403** alanını gösterir.
- **Sonra:** Yeşil ok ve kutu **Kurumsal Kod Adı › Örnek Üniversite Döner Sermaye** alanını gösterir. Her iki görüntü de uygulamanın yerel ortamında aynı fişle çekilmiştir.
- Devretme ve devralma farklı belge akışları olduğu için her düğme kendi görüntüsünü açar. Satın alma ve kurum içi devir görüntülerinde `8403`, alt kod görüntüsünde `8403.1` görünür.
- Diyagramdaki HTTP isteği okunda istek simgesi, yetki kontrolünde kilit, kayıt yüklemede veritabanı, kurum adı parametresinde etiket, XSL kontrolünde filtre, son ekranda monitör simgesi kullan. Kurum adının seçildiği ve ekrana geldiği adımları yeşil yap. Okuma yetkisini düşük vurguyla göster. Masaüstünde ortalanan diyagramın örnekteki üst sınırı 1040 px.

## Renkli teknik maddeler ve PR rotası

- **Varlık API** (mavi) → **Kamu İdaresi** (mor) kayıtlarının `iliskiliKayitNo` alanlarını karşılaştırır. Aynı idarede fişin kodu görünür.
- **Varlık API** (mavi) → Kurumlararası devirde **Muhatap Kamu Birimi** (mor) adını **e-belge servisi** (petrol) isteğine `muhatapKurumAdi` olarak ekler.
- **VİF XSL** (yeşil) → `8403` için geçerli kurum adı **Kurumsal Kod Adı** alanında, `8403.1` ise **Kurumsal Kod** alanında görünür.

varlık modülü için `ortak ata → hotfix/düzeltme` rotasını bir kez çiz. Ortak ata commit’inin `release/demo`, `release/stable` ve `master` branch’lerinin geçmişinde olduğunu aynı kutuda göster. Sırasıyla **PR A**, **PR B** ve **PR C** okların üzerinde yer alır. İş branch’inin kutusunda yalnız adı görünür.

## Git diff paneli

- Yan yana görünüm varsayılan. İki sütunda da satır numaralarının arka planı koyu, numaralar düşük vurgulu gri.
- Sağdaki dosya ağacında yalnız dosya adları ince çerçeve içinde. Klasörler sade metin olarak görünüyor. Seçili dosya koyu maviyle vurgulanıyor.
- **Tam ekran** düğmesi araç çubuğunun en sağında. Yan yana, birleşik ve tam ekran görünümlerinde JetBrains Dark paleti korunuyor.
