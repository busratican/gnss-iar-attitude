# code/

## Hangi tablo hangi betikten

| çıktı | betik | not |
|---|---|---|
| Tablo I (senaryo) | `matlab/gen_scenario_ephemeris.m` | `data/sat.mat` üretir |
| Tablo II–VI | `matlab/gnss_sd_joint_ia.m` | saklanan gürültü, `seed = 1` |
| Tablo VII (PCV duyarlılığı) | `matlab/pcv_sensitivity.m` | |
| Tablo VIII (m > 3) | `python/mgt3_study.py` | bağımsız Python uygulaması |
| Tablo IX + Şekil 2 | `matlab/gen_sweep.m` | `cfg.run_tail = false` |
| Şekil 2'nin çizimi | `python/make_fig_dop_error.py` | `output/sweep_results.mat`'ten |

## İki uygulama neden var

Tablo VIII, MATLAB boru hattından değil ayrı bir Python uygulamasından geliyor.
Bu bilinçli: iki uygulama birbirini denetliyor.

Çapraz kontroller:

- m = 3, σ = 3 mm: Python `P_s = 0.807`, MATLAB teklik oranı `0.807`.
- `validate_extra.m` (MATLAB) ile `mgt3_study.py` içindeki istatistik, aynı
  girdide `Tv = 726.2135252332`, bağıl fark `6.8e-14`.

`matlab/validate_extra.m` boru hattına **bağlı değil**; m > 3 testinin MATLAB
karşılığı olarak duruyor ve bağlamak isteyenler için başlığında nasıl
yapılacağı yazılı.

## Bağımlılıklar

MATLAB R2026a (Navigation Toolbox: `tleread`, `gnssconstellation`, `yumaread`).
Python 3 + NumPy + SciPy. `gen_scenario_ephemeris.m` almanak dosyasını
NAVCEN'den indirir; indirilemezse `data/DURUM.md` sağlama değerini taşır.
