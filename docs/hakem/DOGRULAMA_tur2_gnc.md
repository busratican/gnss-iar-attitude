# Tur 2, GNC hakemi: doğrulama

Tarih: 2026-12-20. Makalenin **en zayıf noktasını en güçlü savunmasına**
çeviren bulgu bu raporda.

## Kapılama argümanı: DOĞRULANDI

Hakem, 50°'lik yanlış sabitlemenin bir MEKF için tehlikeli olmadığını, çünkü
herhangi bir artık kapısının onu yakalayacağını söyledi. Kendi hesabım
(makalenin Tablo I'indeki LOS'lardan, eq (9)'dan):

R_θ = (Gᵀ Σ_b⁻¹ G)⁻¹,  G = [−L[r_k×]] yığını

| hata | Mahalanobis² | σ | χ²₃ kapısı (16.3) |
|---|---|---|---|
| 50° | 1.21e6 | **1102** | yakalar |
| 20° | 1.94e5 | 441 | yakalar |
| 5° | 1.21e4 | 110 | yakalar |
| 1° | 486 | 22.0 | yakalar |
| 0.5° | 121 | 11.0 | yakalar |

Hakem 1046σ demiş, ben 1102σ buluyorum — aynı sonuç.

**Sonuç**: %1.2'lik sessiz hata üst sınırı, yöntem *tek başına tutum kaynağı*
olarak kullanılırsa öldürücü; *kapılama yapan bir süzgece girdi* olarak
kullanılırsa alakasız. Makale ikincisini iddia ediyordu ama bu bağlantıyı
kurmamıştı. Kuruldu.

Olay hızına çevirisi de doğrulandı: 1 Hz'de saatte en çok 44 sessiz hata,
MTBF alt sınırı 1.4 dakika. 1e-5 oranını %95 güvenle göstermek için N = 300.000
gerekir (makale 300 yapıyor).

## R_MEKF: DOĞRULANDI, makaleye eklendi

σ_m = 1 mm, ISS geometrisi:

| | eksen 1 | eksen 2 | eksen 3 |
|---|---|---|---|
| 1σ (derece) | 0.0465 | 0.0495 | 0.0475 |
| 1σ (arcsaniye) | 167 | 178 | 171 |

√tr R_θ: 0.0828° / 0.1657° / 0.2485° (σ = 1/2/3 mm) — makalenin medyan tutum
hatalarıyla (0.085 / 0.187 / 0.265) %5 içinde uyumlu.

Köşegen dışı korelasyonlar −0.121 ile −0.164 arası, paylaşılan A1'den geliyor.
R_θ köşegen kabul edilemez; bu da yazıldı.

## Benim bıraktığım bir hata daha

§IV-C'de "yanlış küme seçen denemelerin %16'sı belirsiz olarak bildirilir"
cümlesi duruyordu. Tabloyu P_s/P_f/P_u'ya çevirdiğimde o sayı tablodan
kayboldu, cümle öksüz kaldı. Düzeltildi: P_u = 1.000, hiçbir epok tutum
döndürmüyor — bu bir **hizmet kaybı**, bütünlük kaybı değil.

## İşlenmemiş, değerli öneriler

- **Tespit gücü boşluğu**: hakem tek kanala 5 mm hata enjekte edince T = 10–16
  çıkıyor (eşik 22.46), yani bayrak kalkmıyor, ama tutum hatası 0.12–0.24°.
  T'nin tespit tabanı (~20 mm) yöntemin doğruluğunun (~2.5 mm) sekiz katı ve
  Tablo VI'nın modellenmemiş terimleri (PCV 1–3 mm, çokyol 5–20 mm) tam bu
  boşluğa oturuyor. Merkezi olmayan χ²₆ ile analitik tespit gücü eğrisi
  verilebilir.
- **Tek epokluğun doğru savunması**: hız değil, önsele bağımsızlık. Yıldız
  izleyicilerin dönüş hızı sınırı var ve Güneş/Dünya/Ay ile körleniyorlar;
  TRIAD iki vektör gözlemi istiyor ve gölgede Güneş sensörü yok. Yöntemin
  gerçek nişi kayıp-tutum kurtarma.
- **L ölçeklemesi**: açısal hata ∝ 1/L, sayım maliyeti ∝ L³. Tablo olarak
  verilirse makale bir tasarım kılavuzu kazanır. Ayrıca üç dik 1 m baz, 1 m'lik
  rijit bir küp demek ve bu çoğu CubeSat'ı dışlıyor — platform sınıfı
  adlandırılmamış.
- **Sensör karşılaştırması**: 172 arcsaniye/eksen. Yıldız izleyiciden (1.5–10″)
  1–2 mertebe kaba, iyi bir Güneş sensörüyle (360″) karşılaştırılabilir,
  manyetometreden (3600″) çok iyi.
- **En kötü durum aday sayısı** verilmemiş, yalnızca ortalama. Gerçek zamanlı
  bütçe en kötüye göre kurulur.
