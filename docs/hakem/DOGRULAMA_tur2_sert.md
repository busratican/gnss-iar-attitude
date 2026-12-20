# Tur 2, en sert hakem: doğrulama

Tarih: 2026-12-20. **Ana itirazı doğrulandı ve makaleye işlendi.**

## İtiraz

"Eşik ayarlanmamıştır" ve "yanlış sabitlemek yerine çözümsüz bildirir"
iddiaları, yalnızca varsayılan σ gerçek hata bütçesine eşitken geçerli.
Makalenin kendi Tablo VI'sı modellenmemiş iki terimi (PCV 1–3 mm, yapısal çok
yol 5–20 mm) testin kalibre edildiği hatadan **büyük** listeliyor.

## Doğrulama: birebir aynı çıktı

Deponun kendi fonksiyonlarıyla, saklı gürültüyle, bağımsız koşum.
σ = 1 mm, N = 300, çözücüye doğru σ söyleniyor:

| sapma (mm) | P_s | P_f | T̄ | medyan (mm) |
|---|---|---|---|---|
| 0 | 1.000 | 0.000 | 5.96 | 2.28 |
| 1.0 | 0.983 | 0.000 | 9.42 | 2.94 |
| 2.0 | **0.663** | 0.000 | 19.70 | 4.29 |
| 3.0 | **0.097** | 0.000 | 35.28 | 5.88 |

Hakem 0.663 ve 0.097 demişti — **birebir aynı**.

2 mm, Tablo VI'nın kendi PCV bandının (1–3 mm) içinde. En iyi geometride, en
düşük gürültüde, makalenin kendi bütçelediği bir terim yöntemi durduruyor.

## σ şişirme testi

Gerçek gürültü 1 mm, PCV sapması 5 mm, çözücüye söylenen σ değişiyor:

| söylenen σ | P_s | T̄ | medyan hata | teori (söylenen σ ile) |
|---|---|---|---|---|
| 1 mm | 0.000 | 70.88 | 8.85 | 2.50 |
| 2 mm | 0.457 | 23.19 | 9.43 | 5.01 |
| 3 mm | **1.000** | 10.31 | **9.43** | 7.51 |
| 5 mm | 0.000 | 3.71 | 9.43 | 12.52 |

İki sonuç:

**1. Pencere var ama dar ve iki yandan kapalı.** σ'yı şişirmek işe yarıyor,
ama o σ "testi çalıştıran değer" olarak seçiliyor — yani makalenin ortadan
kaldırdığını iddia ettiği ayarlanmış sabit geri geliyor.

**2. İki farklı güvenlik kavramı karışıyor.** σ = 3 mm söylendiğinde yöntem
her epokta tek çözüm veriyor, T̄ = 10.31 eşiğin rahatça altında, tamsayılar
doğru — ama medyan hata 9.43 mm, gerçek gürültünün (1 mm) öngördüğü
2.50 mm'nin **3.8 katı**. Yöntem tamsayılar hakkında güvenli, doğruluk
hakkında sessiz.

## P_f kırılamadı

Bütün testlerde, σ üç kat yanlış söylendiğinde bile, **P_f = 0.000**.
Hakemin kendi ifadesiyle "benim tarafımdan kırılamadı". Makalenin en iyi
desteklenen iddiası bu.

## Bedava çıkan teşhis

T̄, σ yanlış söylendiğinde 6'dan sapıyor: büyük söylenirse 2.20 ve 4.95,
küçük söylenirse 19.7 ve 70.9. Yani bir geçiş boyunca T̄ ortalaması, varsayılan
bütçenin gerçekleşenle uyuşup uyuşmadığının göstergesi. İtiraz, bir özelliğe
çevrildi.

## Makaleye işlenenler

- Yeni Bölüm IV-D ve Tablo VII: duyarlılık çalışması
- σ şişirme penceresi ve "eşik ayarlanmamıştır" iddiasının koşullandırılması
- Tamsayı güvenliği ile tutum doğruluğu güvencesinin ayrılması
- T̄'nin teşhis göstergesi olarak önerilmesi
- Özette iddianın koşullandırılması
- Sınırlamalara iki madde
- code/matlab/pcv_sensitivity.m

## İşlenmeyen

- m > 3 uzantısı (dört hakemden üçü istedi)
- 1981–1999 literatürü: ambiguity function method (Counselman & Gourevitch
  1981, Remondi 1984, Mader 1992, Han & Rizos 1996) ve Crassidis/Markley/
  Lightsey 1999. **Yeni kaynak eklemek yazarın kararı.**
