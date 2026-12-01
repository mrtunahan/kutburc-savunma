# KUTBURC Savunma — Oyun Tasarımı

## Fikir

KUTBURC Savunma, Türk tarih ve coğrafyasından esinlenen kale savunmasını bilim kurgu kule savunma mekanikleriyle birleştirir. Kadim geçitlere kurulan Kut Burcu, farklı bölgelerden gelen dalgalara karşı savunulur. Kültürel motifler harita, kale ve marka tasarımında kullanılır; kule savunma döngüsü değişmeden kalır.

## Görsel yön

- Yatay ekranda, çizim tabanlı stilize 2D/3D hissi.
- Bozkır yeşilleri, Orhun'un gök mavisi ve taşı, Demirdağ'ın demir/kızıl tonları, kale yollarının sıcak taş renkleri.
- Her cephede ayrı yol, çevre silueti, engel düzeni ve renk paleti.
- Kule vuruşlarında buz kristalleri, zincir yıldırım, sıcak patlama ışığı; düşman ve dalga uyarıları.
- KUTBURC Savunma arması, taş kale ve sekiz kollu kut ışığı motifiyle çizilir.

## Cepheler

1. **Ötüken / Orman Yolu:** Orman açıklıkları ve korunaklı patika.
2. **Orhun / Taş Yazıtlar:** Mavi vadi, taş sırtlar ve yazıt işaretleri.
3. **Demirdağ / Ergenekon:** Dar, kızıl kaya geçitleri.
4. **Kızıl Elma / Anadolu Kale Yolu:** Son savunma hattı ve taş kale siluetleri.

Her cephe kendi yolu ve kule kurulumunu engelleyen kaya, buz veya yapı engelleriyle oynanır. İlk üç cephe ilerleme sırasıyla açılır. Rastgele Sefer tüm haritaları erişime açarak tekrar oynanabilirliği sağlar.

## Oyun döngüsü ve dalgalar

Oyuncu harita seçer, başlangıç Salvage'iyle savunma kuleleri kurar, düşmanları durdurur, Salvage toplar ve kuleleri yükseltir. Normal sefer 16 dalgadır; düşman sayısı ve canı dalgayla artar. Her dördüncü dalganın son düşmanı baş düşmandır.

İlk dalga oyuncu tarafından başlatılır. Sonraki dalgalar tamamlanan dalgadan beş saniye sonra otomatik başlar. **Hemen Başlat** düğmesi geri sayımı iptal eder. Bir düşman Kut Burcu'na ulaştığında savunma dayanıklılığı azalır; baş düşman daha fazla hasar verir.

### Rastgele Sefer

Her başlatmada dört haritadan biri ve dört zorluk seviyesinden biri seçilir:

| Zorluk | Düşman dayanıklılığı katsayısı |
| --- | ---: |
| Yumuşak | 0,90 |
| Dengeli | 1,00 |
| Zor | 1,25 |
| Destansı | 1,55 |

Bu mod harita açılma ilerlemesini değiştirmez; kazanılan Salvage ve normal zafer ödülleri geçerlidir.

## Sonsuz Mod ve rekor tablosu

Sonsuz Mod her seferde rastgele bir harita seçer ve dalga sınırı olmadan devam eder. Düşman canı her dalgada yaklaşık %5,5, hızı yaklaşık %0,8 artar. Düşman imhaları ve tamamlanan dalgalar skor kazandırır. Kale düştüğünde skor, ulaşılan dalga ve imha sayısı cihazdaki `user://profile.cfg` dosyasına eklenir. En yüksek skor rekoru belirler; tablo en iyi 10 yerel seferi saklar.

## Kuleler

| Kule | Rol | Mekanik |
| --- | --- | --- |
| Yay Kulesi | Dengeli tek hedef | Orta menzil, düzenli ok atışı; isabette ufak ok parçaları |
| Ayaz Kulesi | Kontrol | Buz kristali fırlatır, hedefi kısa süre yavaşlatır ve görsel olarak dondurur |
| Yıldırım Kulesi | Grup hasarı | Tesla bobini biçimli kule; hafif elektrik kıvılcımlarıyla ilk hedeften yakındaki düşmanlara sıçrar |
| Gürbüz Kulesi | Alan hasarı | Mancınık görünümü; kavisli taş mermi atar ve küçük bir patlamayla gruba vurur |

Her kule üç seviyeye kadar yükseltilebilir veya yatırılan Salvage'in bir kısmı karşılığında satılabilir. Kuleler düşman yolunu kapatamaz.

## Düşmanlar ve geri bildirim

Beş farklı siluet ve davranış kullanılır: dengeli akıncı, hızlı koşucu, ağır zırhlı, koruyucu ve baş düşman. Dalga başında uyarı, baş düşman sahaya çıktığında ayrı mesaj/efekt, isabetlerde türe özel ışık ve parçacıklar gösterilir. Nadir Elmaslar ve kalıcı yükseltmeler maçlar arasında ilerleme sağlar.

## Mobil kullanım ve teknik

Arayüz 1600×900 tasarım alanında yatay ölçeklenir. Dokunmatik ve fare aynı kontrolleri kullanır. GL Compatibility rendering Android uyumluluğu için kullanılır. Godot 4.x projesidir. Android APK/AAB için Godot export template, Android SDK/JDK, Gradle şablonu ve yayın imzası gerekir.

## Gelir modeli taslağı

Dalga sırasında reklam gösterilmez. Reklam ve mağaza adapter noktaları projede hazırdır; gerçek reklam ve Google Play Billing bağlantısı yayın hesabı/eklenti kurulumu gerektirir.
