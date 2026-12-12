# Veri durumu

## sat.mat — BAYAT, YENİDEN ÜRETİLMELİ

Bu dosya makalenin Bölüm III'ündeki geometri **değildir**. Ölçülen farklar:

| | Tablo I–III geometrisi | bu `sat.mat` |
|---|---|---|
| ISS ECEF (m) | +2.7698e6, −6.1860e6, −0.4484e6 | −1.4791e6, +6.6332e6, −1.49 |
| yükseklik açıları | 39.70°, 42.96°, 11.39° | 27.53°, 14.32°, 47.90° |
| √tr(P) | 3.1067 | 3.1323 |
| en küçük SD (cycle) | −4.6297 | −5.2085 |

Tablo III, Tablo I ve II'den 4.6e-5 hassasiyetle yeniden üretilebiliyor; yani
Bölüm III kendi içinde tutarlı. Uyuşmayan şey bu `sat.mat` dosyası.

### Doğru senaryo zamanı

`gen_scenario.m` şunu yapıyor:

```matlab
startTime = epoch;              % TLE epoğu = 2024-11-17 02:15:22 UTC
stopTime  = startTime + hours(5);
```

ve bütün konumları `stopTime`'da hesaplıyor. Yani geometri
**2024-11-17 07:15:22 UTC**'ye ait. SGP4 ile bu an için hesaplanan ECEF konumu
Tablo I ile uyuşuyor (basitleştirilmiş TEME→ECEF dönüşümüyle 3.8 km fark);
epoğun kendisinde fark 6165 km. Makale metni şu an yanlış saati yazıyor.

### Yapılacak

`code/matlab/gen_scenario.mlx` dosyasını MATLAB'da çalıştırıp `sat.mat`'i
yeniden üretin, sonra Tablo IV, V, VI, VII ve X'u yeniden hesaplayın.
Gerekli toolbox'lar: Satellite Communications, Navigation, Aerospace.

## noise_s1/s2/s3.mat

Her biri `E` değişkenini tutuyor (3×4×300 standart normal). MATLAB ile Python
uygulamasının aynı gürültüyü görmesi için paylaşılıyor. `noise_s0.mat` yok;
σ=0'da kod yerel `randn`'a düşer, `sig_phi = 0` olduğu için zararsız.

## zarya.tle

NORAD 25544, epok 24322.09401066 → 2024-11-17 02:15:22.5 UTC. Makalenin
belirttiği epokla aynı.
