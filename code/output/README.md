# code/output/

| dosya | üreten | not |
|---|---|---|
| `sweep_results.mat` | `gen_sweep.m` Bölüm B | Tablo IV ve Şekil 2'nin kaynağı. `run_tail = false`, yani Bölüm A atlandı ve `tailRes` boş. |
| `joint_ia_results.mat` | `gnss_sd_joint_ia.m` | Tablo II, III ve V. Yazarın MATLAB R2026a koşumu, `seed = 1`, `sat.mat`. |
| `gen_scenario_*.log` | `gen_scenario_ephemeris.m` | Senaryo üretim logu. |

`gnss_comparisons_results.mat` **kaldırıldı**: eski geometriyle ve `k_pre = 4`
ile üretilmişti, makaledeki hiçbir sayıyı beslemiyor. Ondan gelen zamanlama ve
budama değerleri makaleden de geri çekildi.
