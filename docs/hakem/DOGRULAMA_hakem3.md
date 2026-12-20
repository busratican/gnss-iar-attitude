# Hakem 3 (istatistik) raporunun bağımsız doğrulaması

Tarih: 2026-12-20. En keskin rapor; iki bulgusu bu oturumda **benim yazdığım**
cümleleri çürütüyor.

## 1. Kapalı form karşılaştırması döngüsel: HAKEM HAKLI

Bugün Tablo VI'ya şunu yazmıştım: gözlenen koşullu RMSE'nin `√2σ·DOP_b` ile %2
içinde uyuşması "SD kovaryans modelinin doğru olduğunun nicel kanıtı".

Bu savunulamaz. Doğru sabitlemede `B̂ − B = λU⁻¹E` cebirsel bir **özdeşlik**;
simülasyon E'yi tam olarak `E[e²] = 2σ²tr(P)` veren dağılımdan üretiyor.
Karşılaştırma aynı gürültü modelini aynı doğrusal haritadan iki kez geçiriyor.
Kanıtladığı: kod doğru. Kanıtlamadığı: beyaz, eşit varyanslı, bağımsız faz
gürültüsü varsayımının gerçeğe uyduğu — yani tam da "kovaryans modelinin
doğruluğu".

Ayrıca hakem N=300'de RMSE kestiricisinin örnekleme sd'sini değerin %1.68'i
olarak hesaplamış; yani rapor edilen −1.9/−0.6/−1.0% sapmaları ayırt edilebilir
değil.

**Düzeltildi**: ifade "uygulama tutarlılık kontrolü" olarak yeniden yazıldı,
"kanıt" iddiası kaldırıldı, örnekleme sınırı eklendi.

## 2. "Yanlış sabitleme ~bir dalga boyu kaydırır": 14 KAT YANLIŞ

Bunu da bugün ben yazdım. Doğrulama:

| | |
|---|---|
| bir dalga boyu kayma, e = λ/√3 | 109.9 mm |
| bu değerle havuzlanmış RMSE olurdu | **13.24 mm** |
| makalenin verdiği havuzlanmış RMSE | 156.60 mm |
| 156.60'ı veren başarısızlık başına değer | **1564 mm** = 8.2 dalga boyu |

Sebep hakemin söylediği gibi: uzunluk ön-filtresi yanlış adayı da `‖b̂‖ ≈ L`
olmaya zorluyor. Yani yanlış sabitleme **doğru uzunlukta, yanlış yönde** bir
baz veriyor ve hata 2L = 2000 mm'ye kadar çıkabiliyor. Gözlenen 1564 mm bununla
tutarlı. Karşılık gelen tutum hatası ~50°.

Yanlış açıklama yöntemin risk profilini on kat iyi gösteriyordu. **Düzeltildi.**

## 3. T ~ chi2_6 yüksek DOP'ta kırılıyor: DOĞRULANDI

σ = 2 mm, 4000 deneme, gerçek üçlü için:

| DOP_b | √2σ·DOP/L | ort. T | P(T > 22.46) |
|---|---|---|---|
| 2.42 | 0.007 | 5.91 | 0.0010 |
| 5.04 | 0.014 | 6.02 | 0.0008 |
| 16.20 | 0.046 | 6.92 | **0.0170** |
| 89.79 | 0.254 | 92821 | **0.7515** |
| 252.23 | 0.713 | 9.2e7 | **0.9630** |

nominal: 6.00 ve 0.0010.

Hakem DOP 20'de 0.087 demiş, ben DOP 16'da 0.017 buluyorum — büyüklük farklı,
yön aynı ve DOP 90'da tartışmasız. Sonuç: **Tablo IX'un ">10" bandı testin
kalibre olmadığı bir rejimi raporluyor**, oradaki başarısızlıklar yalnızca
geometriye yüklenemez.

**Düzeltildi**: geçerlilik koşulu `√2σ·DOP_b/L < 0.02` olarak yazıldı
(2 mm'de DOP_b < 7), ve ">10" satırı bu uyarıyla veriliyor.

## 4. Ön-filtre kayıp bütçesi Önerme 1 ile çelişiyor: DOĞRU

"Kayıpsız" diyorduk ama aynı paragrafta epok başına 1.9e-5 kayıp
raporluyorduk. İkisi birlikte duramaz. **Düzeltildi**: κ=4.739'da kayıp yok,
toplam yanlış-ret oranı α; 5.7e-4 yalnızca κ=4 için geçerli.

## Henüz işlenmemiş, karar gerektirenler

- **Tutum bağımlılığı**: hakem aynı ISS geometrisinde rastgele tutumlarla
  teklik oranını 0.16–1.00 arasında bulmuş (ortalama 0.85). Rapor edilen 0.807
  bu dağılımdan tek bir çekiliş. Koşum gerektirir.
- **L belirsizliği**: δL = 2 mm, σ=1 mm'de epokların %14.5'inde doğru üçlüyü
  reddettiriyor. Hakem 2 de bağımsız olarak aynı yeri bulmuştu. Hata bütçesine
  satır ve Σ_b'ye genişletme gerekiyor.
- **Yükseklik bağımlı gürültü**: 16.5°'deki PRN 6'nın gürültüsü 2 kat alınırsa
  yanlış-ret oranı 0.001 → 0.074.
- **Şekil 2'nin 0.87 oranı sabit değil**: DOP ile 0.93 → 0.83 kayıyor ve Tablo
  IX'un kendi bant oranları (0.903, 0.891, 0.853, 0.802) bunu birebir
  doğruluyor. Çizgi öngörülen medyana çevrilirse post-hoc açıklamaya gerek
  kalmaz.
- **Denklem (23)**: R_EB, metindeki 3(5°)-1(7°)-3(2°) dizisinden üretilemiyor
  (en iyi eşleşme max|Δ| = 0.126). Konvansiyon yazılmalı.
- **Yanlış adayda T'nin dağılımı** hiç ele alınmıyor; epok başına ~3e4 üçlü
  test edilirken α'nın test başına olduğu yazılmalı.
