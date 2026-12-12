# GNSS Single-Epoch Integer Ambiguity Resolution for Attitude Determination

Bounded-grid single-epoch integer ambiguity resolution using a known baseline
length and a chi-square DCM orthonormality test.

Yayımlanmamış çalışma. Depo **private**.

## Dizinler

| Dizin | İçerik |
|---|---|
| `paper/` | IEEEtran LaTeX kaynağı |
| `code/matlab/` | Üretim betikleri |
| `code/data/` | Geometri, paylaşılan gürültü, TLE — `DURUM.md`'yi okuyun |
| `code/output/` | Saklanan çalıştırma çıktısı |
| `code/legacy/` | Arşiv; makale sonuçları için kullanılmaz |
| `code/python/` | Eksik Python uygulaması — `EKSIK.md` |
| `docs/` | Referans ve kod denetimi notları |
| `.claude/agents/` | İnceleme ekibinin tanımları |

## Çalıştırma sırası

```matlab
% 1. Senaryoyu üret (code/data/sat.mat yazar). MATLAB gerekir.
%    Almanağı kendisi indirir; gerçek PRN numaraları verir.
run code/matlab/gen_scenario_ephemeris.m   % Tablo I, II, III, IV

% 2. Ana yöntem: gürültü taraması + kanal yanlılığı çalışması
run code/matlab/gnss_sd_joint_ia.m         % Tablo VI, VII, X

% 3. Karşılaştırmalar ve zamanlama
run code/matlab/gnss_comparisons.m         % Tablo XI, Bölüm IV-C, IV-D
```

Üç betik de yollarını kendi konumlarına göre çözer (`mfilename('fullpath')`),
bu yüzden hangi klasörden çalıştırıldıkları fark etmez. Veriyi
`code/data/`'dan okur, çıktıyı `code/output/`'a yazarlar.

`gen_scenario.mlx` eski sürümdür: `gnssconstellation`'ı navigasyon verisi
vermeden çağırdığı için ideal takımyıldız modeli kullanır (bütün uydular aynı
nominal yarıçapta, PRN yok). Karşılaştırma için duruyor.

**Toolbox gereksinimi:** `gen_scenario.mlx` Satellite Communications, Navigation
ve Aerospace toolbox'larını kullanır (`tleread`, `satelliteScenario`,
`gnssconstellation`, `lookangles`, `angle2dcm`). Diğer iki betik sade MATLAB'dır
ve Octave 8.4'te de çalışır — ancak Octave betik içi yerel fonksiyonları
tanımadığı için her fonksiyonu ayrı dosyaya bölmek gerekir.

**Süre uyarısı:** `gnss_sd_joint_ia.m` budama yapmaz. Octave'de σ=2 mm düzeyi
tek başına 15 dakikayı aşıyor. Kısaltmak için `cfg.sigma_list_mm` veya
`cfg.N_mc` düşürülebilir.

## Hangi tablo hangi koddan çıkıyor

| Tablo | Üretici | Durum |
|---|---|---|
| I, II, III | `gen_scenario.mlx` | Üretici var; depodaki `sat.mat` bayat |
| IV (tek farklar) | `gen_scenario.mlx` | A3/S2 değeri hatalı: −3.7785 yerine −3.7825 |
| V (sayım izi) | `legacy/finalv2.mlx` | İşaretli kesir kuralı kullanıyor, üretim koduyla aynı dilde değil |
| VI, VII, X | `gnss_sd_joint_ia.m` | Üretici var; `sat.mat` yenilenince yeniden üretilmeli |
| VIII (N=2000) | **YOK** | `code/python/EKSIK.md` |
| IX (60 geometri) | **YOK** | `code/python/EKSIK.md` |
| XI (zamanlama) | `gnss_comparisons.m` | Değerler mevcut dosyalarla uyuşmuyor; yeniden ölçülmeli |

## Elenen dosyalar

İlk commit'te duruyorlar, `git log` ile erişilebilir:

- `sd_iar_single_epoch.m` — `gnss_sd_joint_ia.m`'in eski kopyası; tek fark
  `cfg.k_bound = 4` gürültü payının eksik olması.
- `comparisons.m` — `gnss_comparisons.m`'in eski kopyası. Tamsayı gerçeğini
  sabit `floor(y_true)` alıyor; doğrusu epok başına `round(y_true - frac(y))`.
  Bu, doğru-sabitleme oranını yapay olarak düşürüyor.

## İnceleme ekibi

| Ajan | Kapsam |
|---|---|
| `havacilik-muhendisi` | Geometri, çerçeve dönüşümleri, yörünge, hata bütçesi |
| `yazilim-muhendisi` | Kodun doğruluğu, sayıların yeniden üretilebilirliği |
| `profesor` | Bilimsel konumlandırma, yenilik iddiası, hakem bakışı |
| `ucus-operasyon` | Operasyonel gerçekçilik |

`ucus-operasyon` yalnızca bir inceleme bakış açısıdır. Hiçbir kurumu temsil
etmez, kurumsal onay ima etmez, yazar listesine veya teşekkür bölümüne girmez.
