<div align="center">
  <img src="assets/logo.svg" alt="KUTBURC Savunma" width="620">
  <p><strong>Türk tarih ve coğrafyasından esinlenen, bilim kurgu mekanikli kale savunması.</strong></p>
  <p>
    <a href="https://mrtunahan.github.io/kutburc-savunma/">Proje sitesi</a> ·
    <a href="docs/REQUIREMENTS.md">Gereksinimler</a> ·
    <a href="docs/GAME_DESIGN.md">Oyun tasarımı</a> ·
    <a href="docs/privacy.html">Gizlilik</a>
  </p>
</div>

## Proje

KUTBURC Savunma, Godot ile geliştirilen yatay ekranlı 2D kule savunma oyunudur. Oyuncu; Ötüken, Orhun, Demirdağ ve Kızıl Elma esintili cephelerde Kut Burcu'nu düşman dalgalarına karşı korur. Stilize 2D çizimler derinlik hissi verir; oyun Android ve masaüstünde çalışacak şekilde tasarlanmıştır.

## Öne çıkanlar

- Dört temalı harita; her haritanın kendine özgü arazi çizimi, yolu ve yapı engelleri
- Farklı rollerde Yay, Ayaz, Yıldırım ve Gürbüz kuleleri
- 16 dalgalı Sefer modu ve beş saniyelik geri sayımdan sonra otomatik başlayan dalgalar
- Her oyunda farklı harita ve zorluk seçen Rastgele Sefer
- Harita ve zorluğu değişen, dalga sınırı olmayan Sonsuz Mod
- Sonsuz Mod için cihazda saklanan en iyi 10 skor ve rekor
- Kule yükseltmeleri, Salvage ekonomisi, nadir Elmas ve kalıcı oyuncu yükseltmeleri
- Kısa ok parçaları, buz kristalleri, hafif elektrik kıvılcımları ve mancınık mermileri

## Godot'ta çalıştırma

1. Godot 4.2 veya üzeri sürümde Project Manager'ı aç.
2. **Import** ile bu depodaki `project.godot` dosyasını seç.
3. Oyunu F5, açık sahneyi F6 ile çalıştır.

Proje `GL Compatibility` renderer kullanır. Android dışa aktarım için ayrıca Godot export templates, Android SDK/JDK, Gradle Android build template ve imzalama anahtarı gerekir. AAB kurulumu için [README_TR.md](README_TR.md) dosyasındaki Android adımlarına bak.

## Belgeler

- [Ürün ve teknik gereksinimler](docs/REQUIREMENTS.md)
- [Oyun tasarımı](docs/GAME_DESIGN.md)
- [Gizlilik bildirimi](docs/privacy.html)
- [GitHub Pages proje sitesi](https://mrtunahan.github.io/kutburc-savunma/)

## Reklam ve mağaza durumu

Reklam ve mağaza adapter noktaları kaynakta bulunur; canlı reklam ağı, Google Play Billing, analitik veya çevrimiçi skor sunucusu entegre edilmemiştir. Mevcut sürüm reklam göstermez ve skor/oyuncu profilini cihazda saklar. Yayın öncesinde gerçek bir SDK eklenirse gizlilik bildirimi ve mağaza metinleri güncellenmelidir.

## Katkı ve lisans

Hata bildirimleri ve geliştirme önerileri için GitHub Issues kullanılabilir. Kaynak kodu ve projeye özel varlıklar MIT lisanslıdır; [LICENSE.txt](LICENSE.txt) dosyasına bak. Godot ve Android araçlarının lisansları kendilerine aittir.
