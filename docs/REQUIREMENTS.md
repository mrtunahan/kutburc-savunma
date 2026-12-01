# KUTBURC Savunma — Ürün ve Teknik Gereksinimler

## 1. Ürün özeti

KUTBURC Savunma; Türk tarih ve coğrafyasından esinlenen haritaları bilim kurgu kule savunma mekanikleriyle birleştiren, yatay ekranlı 2D mobil oyundur. Oyuncu, farklı cephelerden gelen düşman dalgalarına karşı Kut Burcu'nu ve savunma hattını korur.

## 2. Hedefler

- Dokunmatik ekranda rahat oynanan, yatay yönelimli bir kule savunma döngüsü sunmak.
- Harita kimliğini yalnızca renklerle değil; arka plan, rota, arazi ve engel düzeniyle ayırmak.
- Kulelerin görünüşünü, saldırı şeklini ve savaş içi efektlerini anlaşılır kılmak.
- Tek maçlık Sefer ve tekrar oynanabilir Rastgele Sefer ile sınırsız Sonsuz Mod sağlamak.
- Oyuncu ilerlemesi ve Sonsuz Mod kayıtlarını mevcut sürümde cihazda saklamak.
- Android'e dışa aktarılabilen, Godot 4.x tabanlı proje sunmak.

## 3. Hedef platform ve teknik çerçeve

| Alan | Gereksinim |
| --- | --- |
| Oyun motoru | Godot 4.2 veya üstü; proje mobil için GL Compatibility renderer kullanır |
| Ana platform | Android telefon ve tablet |
| İkincil geliştirme platformu | Windows, Linux veya macOS üzerinde Godot editörü |
| Ekran | Yatay yönelim; 1600×900 tasarım alanı, farklı ekran oranlarına ölçeklenir |
| Girdi | Dokunma ve fare tıklaması; aynı temel etkileşimler |
| Görsel yaklaşım | Kodla çizilmiş stilize 2D; derinlikli/3D hissi veren katmanlar |
| Android paket biçimi | APK test için; Google Play dağıtımı için AAB dışa aktarımı hedeflenir |

Android derlemesi için uygun Godot export templates, Android SDK, JDK, Gradle Android build template ve yayın imzası gerekir. Bu depoda hazır APK/AAB, imzalama anahtarı veya mağaza kimliği yer almaz.

## 4. Oyun gereksinimleri

### Haritalar ve rota

- En az dört tema bulunur: Ötüken Orman Yolu, Orhun Taş Yazıtları, Demirdağ/Ergenekon ve Kızıl Elma Anadolu Kale Yolu.
- Her harita arka plan siluetleri, arazi paleti, yol şekli ve yerleştirme engelleri bakımından ayırt edilir.
- Savunma kuleleri düşman yolunu kapatamaz; rota çevresinde kule kurulumuna izin verilmez.

### Modlar

- **Sefer:** Seçilen cephede 16 dalga; her dördüncü dalgada baş düşman. İlk dalga elle başlatılır, sonraki dalgalar beş saniyelik beklemenin ardından otomatik başlar. Oyuncu beklemeyi erken başlatma düğmesiyle atlayabilir.
- **Rastgele Sefer:** Her başlangıçta harita ve Yumuşak, Dengeli, Zor veya Destansı zorluk seviyesinden biri rastgele seçilir.
- **Sonsuz Mod:** Harita/zorluk değişkenliğiyle dalgalar sınır olmadan sürer; ilerledikçe düşman dayanıklılığı ve hızı yükselir.

### Savunma, ekonomi ve ilerleme

- Kuleler Salvage karşılığında kurulur, yükseltilir veya satılır.
- Oyuncu maç içi Salvage kazanır; profil Salvage'i ve nadir Elmaslar kalıcı ilerlemede kullanılır.
- Maç dışında kalıcı hasar, gelir ve kale geliştirmeleri satın alınabilir.
- Sonsuz Mod skoru düşman imhaları ve tamamlanan dalgalardan hesaplanır. Oyun bitince rekor güncellenir ve en iyi 10 sonuç cihazda saklanır.
- Ses, müzik ve titreşim tercihleri yerel profile kaydedilir.

### Kuleler ve düşmanlar

| Kule | Rol ve görsel geri bildirim |
| --- | --- |
| Yay Kulesi | Tek hedefe ok atışı; isabette küçük kırık ok parçaları |
| Ayaz Kulesi | Buz mermisi, yavaşlatma ve hedef üzerinde donma görünümü |
| Yıldırım Kulesi | Tesla bobini silueti, hafif kıvılcımlar ve zincirleme hasar |
| Gürbüz Kulesi | Mancınık silueti, kavisli taş mermi ve alan etkisi |

Düşmanlar hızlı, dayanıklı, koruyucu ve baş düşman gibi farklı savaş rollerine/siluetlerine sahip olmalıdır. Dalga ve baş düşman uyarıları oyuncuya yaklaşan tehdidi bildirmelidir.

## 5. Arayüz ve kullanılabilirlik

- Ana menüden harita seçimi, Rastgele Sefer, Sonsuz Mod, mağaza, rekor tablosu ve ayarlara erişilir.
- Kurulabilir kule, fiyatı ve seçili/uygun yer durumu okunabilir biçimde gösterilir.
- Düşman yolu ve kule menzili, kule yerleştirirken anlaşılır kalmalıdır.
- Dalga, kale dayanıklılığı, Salvage, skor ve düşman ilerlemesi maç sırasında görünür olmalıdır.
- Dokunma hedefleri küçük ekranlarda erişilebilir boyutta tutulmalıdır.
- Savaş efektleri hedefi gizlememeli ve düşük güçlü telefonlarda aşırı parçacık üretmemelidir.

## 6. Reklam, satın alma ve gizlilik sınırı

- Reklam, mağaza ve satın alma entegrasyonları adapter arayüzleri üzerinden genişletilebilir.
- Mevcut kaynak sürümünde reklam SDK'sı, ödeme SDK'sı, analitik, hesap sistemi veya çevrimiçi liderlik tablosu bağlı değildir.
- Mevcut Sonsuz Mod skorları ve oyuncu ilerlemesi `user://profile.cfg` dosyasında yerel olarak tutulur.
- Gerçek SDK veya ağ servisi eklendiğinde davranış, izinler ve gizlilik bildirimi yeniden belgelenmelidir.

## 7. Yayın sitesi ve dokümantasyon

- GitHub deposu Türkçe proje özeti, kurulum adımları, gereksinimler, oyun tasarımı ve gizlilik sayfası içermelidir.
- GitHub Pages sitesi mobil uyumlu olmalı ve depo belgelerine doğrudan bağlantı vermelidir.
- Pages, `main` dalındaki `docs/` dizininden GitHub Actions ile yayımlanmalıdır.

## 8. Kabul ölçütleri

- Godot projesi `project.godot` dosyası üzerinden içe aktarılıp masaüstünde çalıştırılabilir.
- Her dört harita farklı arka plan, rota ve kule kurulum engelleri gösterir.
- Sefer 16 dalgaya ulaşır; dalga arası otomatik sayaç ve erken başlatma kontrolü çalışır.
- Rastgele Sefer harita ve zorluk seçer; Sonsuz Mod kale düşene kadar yeni dalga üretir.
- Sonsuz Mod bitişinde skor kaydedilir; uygulama yeniden açıldıktan sonra yerel rekor listesi korunur.
- Kule görselleri ve saldırı efektleri rollerini ayırt ettirir.
- GitHub Pages `docs/index.html` ana sayfasını ve gereksinim/gizlilik bağlantılarını sunar.

## İlgili belgeler

- [Oyun tasarımı](GAME_DESIGN.md)
- [Gizlilik bildirimi](privacy.html)
- [Godot proje rehberi](../README_TR.md)
