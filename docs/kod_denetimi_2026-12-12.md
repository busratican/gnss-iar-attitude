# Kod ve Veri Denetimi — 12 Aralık 2026

Dört rol ajanı makaleyi ve yüklenen 12 dosyayı bağımsız olarak denetledi.
Aşağıdaki bulgular, her birinin kendi hesabıyla desteklenmiştir.

---

## 1. Belirleyici test: makalenin sayıları hangi geometriden geliyor?

Saklanmış gürültü dosyalarıyla (`noise_s*.mat`) bütün pipeline iki geometri
için ayrı ayrı koşturuldu ve Tablo VI/VII ile karşılaştırıldı:

| σ | büyüklük | Makale (Tablo VI/VII) | Tablo I+II geometrisi | `sat.mat` geometrisi |
|---|---|---|---|---|
| 1 mm | T̄ / T₉₉ | 5.92 / 17.60 | **5.92 / 17.60** ✓ | 5.76 / 17.16 ✗ |
| 1 mm | medyan / P95 | 3.73 / 7.22 | **3.73 / 7.22** ✓ | 3.83 / 7.01 ✗ |
| 1 mm | ort. aday | 21.5/13.1/11.9 | **21.5/13.2/11.9** ✓ | 17.0/20.5/17.5 ✗ |
| 2 mm | T̄ / T₉₉ | 6.05 / 15.44 | **6.05 / 15.44** ✓ | 5.97 / 15.91 ✗ |
| 2 mm | medyan / P95 | 7.65 / 14.72 | **7.65 / 14.72** ✓ | 7.99 / 14.03 ✗ |

Ayrıca Tablo III, Tablo I+II'den **4.6e-5** hatayla; Tablo IV ise `R_EB = BE'`
ile **4.0e-3** içinde (tek dizgi hatası dışında birebir) üretiliyor.
`√tr(P)`: makale 3.11 → Tablo I+II geometrisi **3.1066**, `sat.mat` 3.1323.

**Sonuç: makale kendi içinde tam tutarlı. Bozuk olan `sat.mat`.**
Düzeltme yönü: makale değil, `sat.mat` yeniden üretilmeli.

---

## 2. KRİTİK — Tablo I'in zaman etiketi tam 5 saat hatalı

- TLE alanı `24322.09401066` → **2024-11-17T02:15:22.521 UTC**. Makalenin
  "02:15:22 UTC" ifadesi epok olarak doğru.
- `gen_scenario.m:15`: `stopTime = startTime + hours(5)`, ve bütün konumlar
  `stopTime`'da hesaplanıyor.
- 0.1 s çözünürlükte tarama: Tablo I, epok + tam 5 sa 00 dk 00 s =
  **2024-11-17T07:15:22.521 UTC**'de SGP4 ECEF'e **28.9 m** ile oturuyor.
  Bu, tablonun 5 anlamlı haneye yuvarlamasının mertebesi (±50 m).
- Epoğun kendisinde fark 6165 km.

Tam 5.000000 saatlik ofset, UTC−5 (EST) karışıklığına işaret ediyor.

**Düzeltme:** Metindeki anı **07:15:22 UTC (TLE epoğu + 5 saat)** yapın ve
"using the ISS (Zarya) TLE epoch" ifadesini kaldırın. Tek satırlık düzeltme.

---

## 3. ÖNEMLİ — Tablo II gerçek efemeristen değil

Tablo II'deki üç uydunun yarıçapları: **26559.710 / 26559.715 / 26559.713 km**
— üçü 5 m içinde eşit. Gerçek GPS uyduları belirli bir anda onlarca–yüzlerce km
yarıçap saçılması gösterir; 5 m'lik eşitlik fiziksel olarak mümkün değil. Bu üç
nokta, nominal GPS yarıçaplı kusursuz bir küre üzerine yerleştirilmiş.

Karşılaştırma: `sat.mat`'in uydu yarıçapları 26854.9 / 26604.9 / 26359.2 km
(saçılma 496 km) — gerçekçi bir GPS kümesiyle uyumlu.

Bu, hakemin "PRN numaraları ve efemeris kaynağı" isteğinin mevcut sayılarla
karşılanamayacağı anlamına geliyor; ayrıca "Satellite visibility was computed
with the MATLAB `lookangles`" cümlesi bu konumlarla tutarsız.

**İki dürüst seçenek:**
(a) Tablo II'yi 07:15:22 UTC için gerçek yayın efemerisi/SP3'ten yeniden üretip
    Tablo III/IV/VI/VII'yi de yenilemek — hakemi kapatan yol.
(b) Metinde açıkça "three synthetic LOS directions at nominal GPS radius, not
    from ephemeris" deyip PRN iddiasını ve `lookangles` cümlesini kaldırmak.

Mevcut hâli, sentetik veriyi gerçek efemeris izlenimiyle sunuyor.

---

## 4. ÖNEMLİ — Tablo IV'te dizgi hatası

Tablo I+II geometrisinden tam hassasiyetle üretilen SD'lerin dokuzdan sekizi
Tablo IV ile ≤1e-4 uyuşuyor. Tek fark A₃/S₂:

| | det B | ‖BᵀB/L²−I‖max | son satır |
|---|---|---|---|
| yazılı −3.7785 | +0.999188 | 1.6e-3 | 1.00000 / 0.99945 / 1.00000 |
| doğru **−3.7825** | +0.999998 | 1.8e-5 | **1.00000 / 1.00000 / 1.00000** |

Basılı son satır (1.0001 / 0.9995 / 1.0001) ne eski ne yeni SD'lerle tutarlı.

Ayrıca son satırın yorumu matematiksel olarak hatalı: `‖Bᵀs_j‖ = L` üç belirli
`s_j` için, `BBᵀ`'nin altı serbestlik derecesinden yalnızca üçünü kısıtlar.
Ortogonalliği **kanıtlamaz**.

---

## 5. ÖNEMLİ — Tablo V hiçbir geometriden üretilemiyor

Dört adımın uzunluk artıkları her iki geometrinin üç bazı için de hesaplandı
(altı kombinasyon); hiçbiri yaklaşmıyor:

| | Tablo V | makale geom. b₁/b₂/b₃ | sat.mat b₁/b₂/b₃ |
|---|---|---|---|
| adım 1 | 0.3681 | 0.724 / 0.709 / 0.748 | 0.538 / 0.713 / 0.397 |
| adım 4 | 3.09e-5 | 0.493 / 0.453 / 0.475 | 0.172 / 0.352 / 0.045 |

Ek mantık sorunu: gürültüsüz örnekte gerçek aday için artık ~1e-10 m olmalı,
3.09e-5 m değil. Ayrıca (−2,0,−1) hiçbir bazın gerçek tamsayı vektörü değil
(makale geometrisinde: b₁=(−3,0,−2), b₂=(−5,−4,−2), b₃=(1,−4,−5)).

**Düzeltme:** Tablo V'i silip yerine budama hunisi tablosu koyun: ızgara →
olurlu → uzunluk filtresi → üçlüler → det>0 → çift budama → T<22.46 → seçilen,
artı gerçek üçlünün ve en yakın rakibin T değeri. Bu hem yöntemi gösterir hem
hakemin M3 ve M9 maddelerini birlikte kapatır.

---

## 6. Doğrulanan ve kapanan konular

| Konu | Sonuç |
|---|---|
| İşaret kuralı | Kod `-(phi(:,2:4)-phi(:,1))` = `phi_1j − phi_(k+1),j`, makaleyle **aynı**. Kodda değişiklik gerekmiyor; ters çevirmek det B'yi −0.9992 yapar ve tüm tabloları bozar. |
| Izgara sınırı | Kod `{−7,…,7}` + `|n+δφ| ≤ L/λ + 4√2σ_m/λ` kullanıyor; (eq:interval)'in tam uygulaması. Sabit `{−5..5}` yok. Tablo IX yenilenmesine gerek yok. |
| δφ kuralı | `frac = y − floor(y)` → δφ ∈ [0,1); metin doğru yazıyor. |
| Kovaryans | `kron([2 1 1;1 2 1;1 1 2], U⁻¹U⁻ᵀ)` ortak referans antenden türetildi ve 400 000 örnekli Monte Carlo ile doğrulandı (maks. bağıl sapma %0.6). |
| Eşikler | χ²₆(0.999)=22.4577 ✓, χ²₁(1−1e−6)=23.9281 ✓, 4σ kaybı 6.33e-5 ✓, L/λ=5.2550 ✓, anti-LOS konisi 17.87° ✓ |
| `BE` | `BEᵀBE − I` maks 1.1e-16, det = +1.000000000000. Kodun kullandığı gövde→ECEF matrisi **R_EB = BEᵀ**. Tablo IV yalnızca bununla tutarlı (`BE` ile fark 1.252). |
| Prop. 1 ve 2 | Cebirleri doğru (Cauchy–Schwarz ve Lagrange adımları). |
| Uzak alan | Model hatası maks 1.38e-7 cycle → baz yanlılığı 2.5e-8 m. İhmal haklı ama makale sayıyı vermiyor. |

---

## 7. Yapısal eleştiriler

**Yöntem yalnızca tam üç uydu için tanımlı.** `b = λU⁻¹y` denklemi U kare ve
tersinirken geçerli. Dördüncü uyduyu kullanamıyor, yani yanlış sabitlemeyi
yakalamanın tek doğal yolu olan fazlalığı atıyor. Metin bu kapsam kısıtını hiç
yazmıyor. Teunissen'in "verilen bilgiyi tam kullanmıyor" eleştirisinin gerçekten
ısırdığı nokta burası; makale o eleştiriye hiçbir yerde cevap vermiyor
(`ad hoc`, `suboptimal` gibi terimler metinde hiç geçmiyor).

**DÜZELTME (15 Ara 2026):** Bu eleştiri Teunissen (2011)'de değil, **Teunissen
(2010), J. Geodesy 84:433-447** (`teunissen2010compass`) içinde. Doğrudan
doğrulandı: Bölüm 1, "such methods are still ad hoc as this validity check does
not do full justice to the given information"; Bölüm 3.2, "Although good results
are reported, the baseline constraints are still not used to their fullest".
Cevap o kaynağa verilmeli.

**Sessiz yanlış sabitleme.** Tablo IX'da ortalama `Unique` 0.974 / `Correct`
0.934 (0° maske) ve 0.980 / 0.890 (10° maske). Epokların %4–9'unda tek bir
kabul edilebilir üçlü var ve yanlış. Testten sonra epok başına ortalama bir
aday kaldığı için yöntemin itiraz edecek ikinci adayı yok. Tablo X'e göre
yanlış sabitlemenin medyan baz hatası 1189 mm.

**Doğruluk, belgelenmiş ISS gereksiniminin altında.** 1 m kolda 1 mm = 1 mrad.
Makalenin kendi sayılarıyla 0.64° (1 mm), 1.24° (3 mm), 2.5–2.7° (60 sentetik
geometri), hepsi 3σ. ISS tutum gereksinimi 0.5° (3σ) [Gomez 2005/2006]. Yöntem
bağımsız bir uçuş tutum kaynağı değil, filtre girdisi olarak konumlandırılmalı.

**T yanlış adaylarda kalibre değil.** T'nin χ²₆ olması yalnızca doğru aday için
geçerli; yanlış tamsayı kümesinde g = O(1) ve doğrusallaştırma geçersiz. Makale
min-T seçimini ve 22.46 eşiğini yanlış adaylara da uyguluyor. Min-T bir sıralama
sezgiseli, 22.46 ise yalnızca doğru hipotez altında kalibre bir kabul testi
olarak konumlandırılmalı.

**Diferansiyel PCV hiç tartışılmıyor.** Anten faz merkezi değişimi SD'de iptal
olmaz, uydu yönüne bağlıdır (kanal sapması gibi sabit değildir) ve gerçek
donanımda mm mertebesindedir — yöntemin 3.7 mm'lik hata bütçesiyle aynı
büyüklükte. Ne varsayımlarda ne Limitations'ta geçiyor. En büyük tartışılmamış
terim bu.

---

## 8. Üretici kodu olmayan tablolar

**Tablo VIII (N=2000)** ve **Tablo IX (60 sentetik geometri)**: MATLAB
betiklerinde `cfg.N_mc = 300` sabit; saklanmış gürültü dosyaları da yalnızca
N=300 içeriyor (`E` 3×4×300). LOS örnekleme ve `DOP_b` ifadesi yüklenen hiçbir
dosyada geçmiyor. Makale bunları "the Python implementation"a atfediyor; o
uygulama teslim edilmemiş.

Özetin "2000 denemede %99.95", "%99.8", "%99.85–99.90" ve "0.97–0.995"
iddialarının tamamı bu iki tabloya dayanıyor. Python kodu teslim edilmezse bu
cümleler N=300 sonuçlarıyla yeniden yazılmalı.

---

## 9. Küçük tutarsızlıklar

| Nerede | Sorun | Düzeltme |
|---|---|---|
| §IV-B | "7.8 mm median at 2 mm" | Tablo VI 7.65 diyor; makale geometrisi 7.65 veriyor. 7.65 yapın. |
| §IV-E ↔ Tablo IX | 0.938/0.873 ↔ 0.934/0.890 | Farklı koşumlardan; birini seçin. |
| §III elevasyonlar | 11.4/39.7/43.0 artan sırada | S₁S₂S₃ sırası 39.70/42.96/11.39. Sırayı düzeltin veya "in ascending order" yazın. |
| §IV-A | "1100–1210 feasible grid points" | 1 mm'de doğru; 2 mm'de 1100–1298, 3 mm'de 1146–1325. "at 1 mm" ekleyin. |
| Tablo VI, σ=0 | TODO "1e-6 m taban" diyor | Kod `max(σ,1e-4)*1e-3` = **1e-7 m**. (Uzunluk ön-filtresinin 1e-6 m tabanı ayrı bir sayı.) |
| Tablo X | "residual 0.01 cyc" | 1σ **rastgele** artık (`cal_res*randn`), "fixed 0.01" ise deterministik sapma. Farkı yazın. |
| §III | R_EB basılmamış | `R_EB = BEᵀ`'yi 4 haneyle basın. |
| §II-E | κ = 4 | κ = √22.46 = 4.7389 yapılırsa zincir Proposition 1 ile birlikte kayıpsız olur. Tek satır. |

---

## 10. Eylem listesi

| # | Nerede | Eylem | Etiket |
|---|---|---|---|
| 1 | `code/data/sat.mat` | Tablo I+II'den yeniden üret, `BE` korunur; üreten betiği repoya ekle | KRİTİK |
| 2 | §III ilk paragraf | Zamanı 07:15:22 UTC yap, "TLE epoch" ifadesini kaldır | KRİTİK |
| 3 | Tablo II + §III | Gerçek efemerisle yenile **veya** sentetik olduğunu açıkça yaz | ÖNEMLİ |
| 4 | Tablo IV | A₃/S₂ = −3.7825; son satır 1.0000/1.0000/1.0000; yorumu düzelt | ÖNEMLİ |
| 5 | Tablo V | Sil → budama hunisi tablosu | ÖNEMLİ |
| 6 | Katkı listesi | Proposition 2'den sonra dürüstçe yeniden yaz | ÖNEMLİ |
| 7 | §II / Limitations | Hata bütçesi tablosu + diferansiyel PCV | ÖNEMLİ |
| 8 | Limitations | Bütünlük izleme yokluğu, m>3 kapsam kısıtı, filtre girdisi konumlandırması | ÖNEMLİ |
| 9 | §IV-C veya yeni alt bölüm | Teunissen (2011) "ad hoc" eleştirisine cevap | ÖNEMLİ |
| 10 | `code/python/` | Tablo VIII ve IX'un üretici kodunu teslim et, yoksa özeti N=300'e indir | ÖNEMLİ |
| 11 | muhtelif | §9'daki küçük tutarsızlıklar | KÜÇÜK |

---

## 11. Doğrulanamayanlar

- Tablo VIII ve IX'un hiçbir yönü (üretici kod yok).
- σ=3 mm ortak aşamasının tam sayıları (epok başına ~1e5 üçlü, zaman sınırı).
- Tablo X'un birebir sayıları (`rand`/`randn` MATLAB akışına bağlı, saklanmış
  gürültü yok).
- Tablo XI (donanım bağımlı). Çift budamanın 69–288× hızlanma iddiası ampirik
  olarak test edilmedi; Proposition 1'in cebiri doğru.
- `sat.mat` uydularının hangi PRN'lere karşılık geldiği.
- TEME→ECEF dönüşümünde kutup hareketi ve nutasyon ihmal edildi (~10 m); 28.9 m
  eşleşmesini açıklamaya yeterli, 5 saatlik farkı etkilemez.
