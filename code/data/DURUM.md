# Veri durumu

## sat.mat — GÜNCEL (15 Aralık 2026)

Gerçek YUMA almanağından üretildi. Önceki dosya bayattı ve makalenin hiçbir
sayısını üretmiyordu; o kayıt aşağıda tutuluyor.

| | değer |
|---|---|
| Üretim anı | 2024-11-17 07:15:22.521 UTC (TLE epoğu + 5 saat) |
| ISS ECEF | +2 769 793.5, −6 185 976.7, −448 415.8 m |
| Tablo I ile fark | 24.5 m |
| Almanak | `322.alm`, 2024 günü 322, YUMA |
| Almanak SHA-256 | `60612d8eedf70f66e47e868ba63d5c344f50c874f25a87e6afba192c9334912c` |
| MATLAB | 26.1.0.3346908 (R2026a) Update 5 |
| Seçilen uydular | PRN 5, 6, 13 |
| DOP_b | 1.76992 |
| cond(U) | 1.29 |
| det U | −0.9682 |
| Duyarlılık vakası | PRN 5, 17, 22 — DOP_b 3.0870 |

### Seçim kuralı

Görünürlük maskesi 0° (420 km'de Dünya limbi yerel −20° civarında). Seçim
kısıtı: en alçak uydunun elevasyonu ≥ 10° — gerekçe, alçak elevasyonda anten
faz merkezi değişiminin ve yapısal çok yolluluğun en büyük olması ve 1 m bazın
iki anteni için ortak mod olmaması. Bu kısıtı sağlayan 164 üçlü arasından
DOP_b'si minimumun %1'i içinde kalanlar alınır, aralarından PRN toplamı en
küçük olan seçilir.

Band kuralı kullanılıyor çünkü en iyi iki üçlü yalnızca %0.11 arayla
(1.7699 ve 1.7719); saf argmin, almanağın km mertebesindeki yörünge hatasına
karşı kararsız kalırdı.

DOP dağılımı: 14 görünür uydunun 363 geçerli üçlüsü için min 1.753,
medyan 3.289, maks 344.5.

### Kaynak alanları

Dosya 24 alan taşıyor: `gen_time`, `gen_script`, `gen_alm`, `alm_sha256`,
`frame`, `sat_prn`, `sel_rule`, `mask_angle`, `sel_min_elev`, `dop_b`,
`dop_top5`, `dop_margin`, `dop_median`, `dop_median_sel`, `dop_tol`,
`vis_prn`, `sens_prn`, `sens_dop`, `matlab_ver` ve verinin kendisi.

Koşum logu: `code/output/gen_scenario_2026-12-15.log`

### İkinci vaka

`gen_scenario_ephemeris.m` içinde `forcePRN = [5 17 22]` ve
`outName = 'sat_median.mat'` ile üretilir. Analiz betiklerinde
`scenarioFile = 'sat_median.mat'` yapılır.

## Önceki (bayat) dosyanın kaydı

14 Aralık'a kadar depoda duran dosya `ecefpos = [−1.4791e6, +6.6332e6, −1.49]`
taşıyordu; z bileşeni neredeyse tam sıfır, yani ekvator üzerinde. Bu konum ne
TLE epoğuna ne epok+5 saate ait; 48 saatlik 1 saniyelik taramada bu TLE'ye en
yakın yaklaşım 10.9 km. Dosya elle kurulmuş ya da başka bir deneyle üzerine
yazılmıştı ve hangi senaryodan geldiğini gösteren hiçbir alan taşımıyordu.
Makalenin Tablo I–VII'si o dosyadan çıkmıyordu. Yukarıdaki kaynak alanları tam
olarak bunun tekrarını önlemek için eklendi.

## noise_s1/s2/s3.mat — DEĞİŞTİRİLMEYECEK

Her biri `E` değişkenini tutuyor (3×4×300 standart normal). Geometriden
bağımsız ham çekiliş olduğu için eski/yeni geometri karşılaştırmasını mümkün
kılan şey bunların sabit kalması. Yeniden üretilmemeli. N=2000 çalışması için
**yeni** bir dosya eklenmeli, mevcutlar korunmalı.

## zarya.tle

NORAD 25544, epok 24322.09401066 → 2024-11-17 02:15:22.521 UTC.


## 22 Aralık 2026 — m > 3 için yeniden üretim

`sat.mat` yeniden üretildi; eski dosyadan farkı yalnızca **eklenen alanlar**:

| alan | boyut | ne |
|---|---|---|
| `vis_pos` | 14 × 3 | görünür uyduların ECEF konumları |
| `vis_los` | 14 × 3 | birim LOS vektörleri |
| `sel_in_vis` | 3 × 1 | seçilen üçlünün vis listesindeki satırları: [1 2 5] |

Seçim değişmedi: PRN 5/6/13, DOP_b = 1.769923. Tablo I ve II–VII'yi besleyen
hiçbir değer etkilenmiyor.

SHA-256: `9dc9df24d6c5da5034b908eb47e9949fd008e4d3026c533df58e57952e52f95f`
