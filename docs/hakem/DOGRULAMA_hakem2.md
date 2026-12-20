# Hakem 2 (GNSS tutum / donanım) raporunun bağımsız doğrulaması

Tarih: 2026-12-20. Doğrulayan: oturumun kendisi, makalede **basılı** U ve Y
değerlerinden, yazarların kodu kullanılmadan.

## M1 — dizi geometrisi hatası: DOĞRULANDI (uzunluk), ABARTILI (diklik)

E[T] = 6 + λ_merkezsizlik, λ = gᵀ(JΣ_bJᵀ)⁻¹g, eşik 22.4577.

### Kol uzunluğu hatası, σ_m = 1 mm

| ΔL | hakem | bu doğrulama | sonuç |
|---|---|---|---|
| 1 mm | 8.2 | **8.21** | güvenli |
| 2 mm | 14.9 | **14.87** | güvenli |
| 3 mm | 26.1 | **25.97** | eşiği aşar |
| 5 mm | 61.8 | **61.41** | eşiği aşar |

Hakemin sayıları doğru. Tolerans gerçekten ~2-3 mm.

### Diklik hatası, σ_m = 1 mm

| θ | yanal | hakem | bu doğrulama |
|---|---|---|---|
| 0.1° | 1.7 mm | 8.3 | **7.08** |
| 0.2° | 3.5 mm | 15.1 | **10.32** |
| 0.3° | 5.2 mm | 26.5 | **15.74** |

Hakem diklik hatasını yaklaşık 1.7 kat abartmış; 0.3°'de eşik AŞILMIYOR.
Muhtemelen tek eksen yerine iki ekseni birden döndürmüş. Yön doğru, büyüklük
yanlış: diklik toleransı ~0.4-0.5°, 0.3° değil.

## Gürültüyle ölçekleme: hakemin atladığı, ters yönde önemli bir nokta

Aynı ΔL = 3 mm için:

| σ_m | E[T] |
|---|---|
| 1 mm | 25.97 |
| 2 mm | 10.99 |
| 3 mm | 8.22 |

Yöntem geometri hatasına **en çok düşük gürültüde** duyarlı. Sezgiye aykırı ama
doğru: eşik gürültüye göre kalibre edildiği için sabit bir sistematik hata,
gürültü tabanı düştükçe daha görünür ve daha yıkıcı oluyor. Hakem "3 mm
gürültüde tolerans üç kat gevşer" demiş; doğru yönde ama sonucu makalenin
lehine çeviriyor: iyi bir alıcıda sorun daha büyük.

## Diğer aritmetik: tamamı doğru

| iddia | hakem | doğrulama |
|---|---|---|
| Alüminyum 1 m, ΔT=100 K | 2.3 mm | **2.3 mm** |
| CFRP 1 ppm/K, ΔT=100 K | 0.1-0.2 mm | **0.10 mm** |
| Kablo 50 ppm/°C, ΔT=50 °C, 10 çevrim | 0.027 çevrim | **0.025 çevrim** |
| Zaman etiketi 130 ns × 7.66 km/s | 1 mm | **1.00 mm** |

Alüminyum kol bulgusu ciddi: tek başına yöntemi eşiğin üstüne taşıyor.
