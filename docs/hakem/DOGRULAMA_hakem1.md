# Hakem 1 (IAR kuramı) raporunun bağımsız doğrulaması

Tarih: 2026-12-20.

## Soru 2 — gürültü nasıl üretiliyor? EN ÖNEMLİ BULGU

Hakem, makalenin "σ_m gürültüsü **tek farklara** eklenir" cümlesiyle
eq:sigma'nın 2σ_m² ve Ξ⊗P yapısının çeliştiğini, çelişki gerçekse Bölüm IV'ün
ana doğrulama iddiasının geçersiz olduğunu söyledi.

**Kod doğru, metin yanlıştı.** `gnss_sd_joint_ia.m` satır 259-264:

```matlab
% Simulated measurement: noise on every satellite-antenna phase, then single differences
ph = geo.phi + sig_phi*randn(3,4);        % cycles
y  = -(ph(:,2:4) - ph(:,1)) + bias;
```

Gürültü 3 uydu × 4 antenin fazlarına ekleniyor, tek farklar sonra
oluşturuluyor. Dolayısıyla SD varyansı 2σ_m² ve bazlar A1 üzerinden
korelasyonlu — tam olarak eq:sigma'nın varsaydığı yapı. Hakemin şüphesi yerinde
ama kusur kodda değil, metindeydi. Cümle düzeltildi.

Bu, hakemin "bu açıklığa kavuşmadan Bölüm IV hakkında karar veremem" dediği
noktaydı.

## Ö8 / Soru 3 — çıkarılan iki yanlılık satırında P_f kaçtır?

Hakem, Tablo X'ten çıkardığımız iki satırın (β=0.1 ve düzgün dağılım) güvenlik
iddiasının sınanması gereken yer olduğunu, orada bir kısım epok *tek* aday
veriyorsa yöntemin güvenle yanlış tutum döndürdüğünü söyledi.

**Veri elimizde ve iddia AYAKTA.** Yazarın 20 Aralık koşumundan:

| vaka | unique | P_f_silent | P_s | P_f | P_u |
|---|---|---|---|---|---|
| ideal | 1.000 | 0.000 | 1.000 | **0.000** | 0.000 |
| β=1e-3 | 0.997 | 0.000 | 0.997 | **0.000** | 0.003 |
| β=1e-2 | 0.000 | 0.000 | 0.000 | **0.000** | 1.000 |
| β=1e-1 | 0.000 | 0.000 | 0.000 | **0.000** | 1.000 |
| β~U[0,1) | 0.000 | 0.000 | 0.000 | **0.000** | 1.000 |
| kal. 1σ=1e-2 | 0.590 | 0.000 | 0.590 | **0.000** | 0.410 |
| kal. 1σ=1e-3 | 1.000 | 0.000 | 1.000 | **0.000** | 0.000 |

P_f her satırda sıfır. İki satırı çıkarmak, iddiayı destekleyen kanıtı
çıkarmıştı. Geri konuldu, tablo P_s/P_f/P_u biçimine geçirildi.

## Doğrulanan metinsel hatalar

| hakem notu | durum |
|---|---|
| K6: "%5 içinde" ile "%2 içinde" çelişiyor | doğru, %5 cümlesi silindi |
| K7: 31 yerine 26.5 (taban başına ortalama) | doğru, düzeltildi |
| Ö9: metin 1e-6 m, tablo 1e-6 mm | doğru, tablo düzeltildi |
| K3: "3·α_p kayıp" Önerme 1 ile çelişiyor | doğru, cümle kaldırıldı |
| K1/K2: markboth başlıkla ve dergiyle uyumsuz | doğru, Electrica'ya çevrildi |

## Henüz yanıtlanmamış, karar gerektiren noktalar

- Ö1: LAMBDA öncesi literatür (Sutton patenti US 6,256,583; Crassidis/Markley/
  Lightsey ortonormallik tabanlı çözüm). Yenilik iddiasının yeniden
  konumlandırılması gerekebilir. **Kaynak eklemek yazarın kararı.**
- Ö3: yanlış sabitleme için birleşim sınırı türetilmesi — gerçek bir katkı olur
- Ö4: Önerme 2'nin "Remark" düzeyine indirilmesi
- Ö6: N=300 -> N=10^4, ISS senaryosunda tutumun rastgeleleştirilmesi
- Hakem 2 M1: dizi geometrisi hatası için (A6) ve duyarlılık tablosu
