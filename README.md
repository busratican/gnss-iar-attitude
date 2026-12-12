# GNSS Single-Epoch Integer Ambiguity Resolution for Attitude Determination

Bounded-grid single-epoch integer ambiguity resolution using a known baseline
length and a chi-square DCM orthonormality test.

Bu depo makalenin LaTeX kaynağını, MATLAB simülasyon kodunu ve makale üzerinde
çalışan inceleme ajanlarının tanımlarını bir arada tutar.

## Dizinler

| Dizin | İçerik |
|---|---|
| `paper/` | IEEEtran LaTeX kaynağı (`main.tex`, `refs.bib`, `figures/`) |
| `code/matlab/` | Simülasyon ve karşılaştırma betikleri |
| `code/data/` | Geometri (`sat.mat`), paylaşılan gürültü (`noise_s*.mat`), ISS TLE |
| `docs/` | Referans denetimi ve inceleme notları |
| `.claude/agents/` | İnceleme ekibinin ajan tanımları |

## Derleme

```bash
cd paper && latexmk -pdf main.tex
```

Revizyonları renkli görmek için `main.tex` içindeki `\showrevfalse` satırını
`\showrevtrue` yapın.

## Kodu çalıştırma

Kod MATLAB R2017b+ için yazılmıştır. GNU Octave ile çalıştırmak için betik içi
yerel fonksiyonları ayrı dosyalara bölmek gerekir (Octave bunları betik sonunda
tanımıyor) ve `physconst('LightSpeed')` yerine sabit değer konmalıdır.

## İnceleme ekibi

`.claude/agents/` altındaki dört rol, makaleyi farklı açılardan denetler:

| Ajan | Kapsam |
|---|---|
| `havacilik-muhendisi` | Geometri, çerçeve dönüşümleri, yörünge, hata bütçesi |
| `yazilim-muhendisi` | Kodun doğruluğu, makaledeki sayıların yeniden üretilebilirliği |
| `profesor` | Bilimsel konumlandırma, yenilik iddiası, literatür, hakem bakışı |
| `ucus-operasyon` | Operasyonel gerçekçilik; yörüngede neyin bozulacağı |

`ucus-operasyon` yalnızca bir inceleme bakış açısıdır. Hiçbir kurumu temsil
etmez, kurumsal onay ima etmez, yazar listesine veya teşekkür bölümüne girmez.

## Durum

Bu, yayımlanmamış bir çalışmadır ve depo **private**'dır.
