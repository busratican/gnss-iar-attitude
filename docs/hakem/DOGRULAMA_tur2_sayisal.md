# Tur 2, sayısal yöntemler hakemi: doğrulama

Tarih: 2026-12-20. Rapor çoğunlukla olumlu; bir gerçek kod hatası buldu.

## 1. σ=0 satırındaki 0.001°, sayısal yapay değer: DOĞRULANDI

İki ayrı kusurun çarpımı.

**(a) truth ECEF farkından kuruluyordu.**

| kurulum | ‖BᵀB − I‖_F |
|---|---|
| `Ae(:,2:4) - Ae(:,1)` (ECEF farkı) | 5.96e-10 |
| `L*R_true` (gen_sweep.m'deki yol) | 3.69e-16 |

`eps(|B0|) = 9.31e-10 m`. Altı mertebe fark. Aynı depoda aynı nicelik iki
farklı yoldan hesaplanıyormuş.

**(b) arccos küçük açılarda çöküyor.** Kontrollü test, bilinen açı veriliyor:

| gerçek açı (°) | acos | 2·asin |
|---|---|---|
| 1e-8 | **0.000** | 1.000e-8 |
| 1e-7 | **0.000** | 1.000e-7 |
| 1e-6 | 1.207e-6 | 1.000e-6 |
| 1e-5 | 1.010e-5 | 1.000e-5 |
| 1e-3 | 1.000e-3 | 1.000e-3 |

arccos, 10⁻⁷ derecelik gerçek bir açı için **tam olarak sıfır** döndürüyor.
θ = arccos(1−ε) ≈ √(2ε) olduğu için izdeki hata karekökle büyüyor.

**Düzeltildi**: `gnss_sd_joint_ia.m` artık `bl_true = L*R_true` kuruyor, ve
hem orada hem `solve_epoch.m`'de açı `2*asind(‖R−R̂‖_F/(2√2))` ile
hesaplanıyor. Bu, cebirsel olarak özdeş ama θ→0'da iyi koşullu.

σ=1/2/3 mm satırları etkilenmez (0.085–0.265° düzeyinde iki formül aynı);
yalnızca σ=0 satırı değişecek: 0.001° → ~1e-6°. **Yeniden koşum gerektirir.**

## 2. Izgara 15³ = 3375, makale 11³ diyor: DOĞRULANDI

`nmin = floor(-L/λ)-1 = -7`, `nmax = ceil(L/λ)+1 = 7`, eksen başına 15 nokta.
Uygunluk sınırı bunu baz başına ≤11'e indiriyor, yani makalenin 1331'i
*süzgeçten sonraki* sayı için doğru — ama "sayılır" (enumerated) kelimesi ham
ızgarayı ima ediyor ve gömülü bir uygulamanın bellek bütçesi ham sayıya göre
kurulur. **Makaleye yazıldı.**

## 3. Hakemin asılsız çıkan dört endişesi (yazarın lehine)

- `U⁻¹`: kod `U \ (C*lambda)` kullanıyor, `inv()` değil. DOP 218'de bile bağıl
  hata 1.66e-12, o geometrinin 2.1 metrelik fiziksel hatası yanında hiçbir şey.
- `g`'de katastrofik iptal yok: tam bir sabitten (1) çıkarma bağıl hata
  üretmez, σ=0'da bile 9 anlamlı hane korunuyor.
- `JΣJᵀ` iyi koşullu: ISS'te cond = 5.41; rcond eşiği rejim içinde hiç
  tetiklenmiyor.
- `floor()` yuvarlaması değişmez: eq (6)'ya yalnız n+δφ giriyor, bir kayma
  olsa bile `‖b̂(n,δφ) − b̂(n+1,δφ−1)‖ = 0` (tam sıfır).

## 4. Tekrarlanabilirlik iddia edilenden güçlü

Hakem Octave + OpenBLAS ile (MATLAB'ın MKL'i yerine) ve farklı bir kod yolundan
(budamalı) koşturup Tablo I'in her hücresini basılan hassasiyette yeniden
üretti. En dar karar marjı 3 mm'de |T₂ − T_thr| = 0.0175 (bağıl 7.8e-4), kayan
nokta sapması ≤ 9.1e-16. Güvenlik çarpanı ~10¹². Hiçbir uygulama farkı hiçbir
kararı çeviremez.

Bu, "bit düzeyinde tekrarlanabilir" yerine daha güçlü ve daha doğru bir ifade:
*seçilen tamsayı kümesi ve teklik kararı uygulamadan bağımsızdır.*

## 5. İşlenmemiş

- "Çift budamadan sonra üçlü sayısı bire düşer" yalnızca 1 mm'de doğru;
  2 mm'de 2.23, 3 mm'de 10.86 (maks 17). Seviyeye göre ayrı verilmeli.
- Tablo I budanmamış yoldan, Tablo III budanmış yoldan üretiliyor; hangisinin
  hangisi olduğu makalede yazmıyor.
- `det(B) = 0` determinant testinden geçiyor, `rcond` koruması yakalıyor; ama
  rcond ile atlanan aday `nPass` sayımına girmiyor.
