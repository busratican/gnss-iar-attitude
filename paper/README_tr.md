# Revize makale – LaTeX projesi (15 Kasım 2026)

Bu proje, izlenen değişiklikleri kabul edilmiş revize makaleyi IEEEtran dergi biçiminde içerir.

## Dosyalar

| Dosya | İçerik |
|---|---|
| `main.tex` | Makalenin tamamı (IEEEtran, `journal` seçeneği) |
| `refs.bib` | 15 kaynak (9 mevcut, 6 yeni). 19 Kasım'da Crassidis et al. (1997), Hauschild et al. (2020), Liu et al. (2023) ve Hofmann-Wellenhof et al. (2007, ders kitabı) çıkarıldı; Wang et al. (2009) C-LAMBDA cümlesine eklendi. Uzay aracı bağlamı mevcut kaynaklardan (Teunissen 2012, Teunissen 2011, Giorgi & Teunissen 2013) karşılanıyor.
| `figures/geometry.tex` | Şekil 1 (TikZ): ISS anten dizisi ve üç uydu. Ölçeksiz şematik. |

## Derleme

- **Overleaf:** New Project → Upload Project ile zip dosyasını yükleyin. Derleyici: pdfLaTeX.
- **Yerel:** `latexmk -pdf main.tex`
  (ya da `pdflatex main` → `bibtex main` → `pdflatex main` → `pdflatex main`)

## Revizyon vurgusu

`main.tex` başındaki `\showrevfalse` satırını `\showrevtrue` yaparsanız, bu revizyonda eklenen veya değiştirilen metin mavi görünür. Bu, yalnızca bu turdaki düzeltmeleri işaretler, ilk gönderimden bu yana sizin yaptığınız değişiklikleri değil. Dergiye "değişiklikleri vurgulanmış sürüm" gönderecekseniz kendi değişikliklerinizi de `\rev{...}` ile sarın. Gönderim için `\showrevfalse` bırakın.

## Word sürümünden farklar

- Kaynakça `thebibliography` yerine BibTeX ile yönetiliyor.
- Word dönüşümündeki kırık atıflar ve denklem atıfları `\cite`, `\eqref` ve `\ref` ile düzeltildi. Kaynakçadaki "00" kalıntısı da yok.
- Şekil 1 yeniden çizildi. Orijinal TikZ kodunuz varsa `figures/geometry.tex` dosyasını onunla değiştirin.
- Tablo IX'un kaymış sütunları düzeltildi.
- Giriş'teki "Its computational cost" ifadesi "The computational cost of C-LAMBDA" oldu. Araya eklenen yeni cümle yüzünden "Its" belirsiz kalıyordu.
- Zamanlama paragrafına Proposition 1'e bir atıf eklendi: budamalı ve budamasız kuralların aynı üçlüyü seçmesi artık teoremle açıklanıyor.
- 19 Kasım: MC-LAMBDA ile ilişki güçlendirildi. Yeni Bölüm II-F ("Relation to the MC-LAMBDA Objective") MC-LAMBDA amaç fonksiyonunu veriyor ve Proposition 2 ile T istatistiğinin bu fonksiyonun kısıt teriminin birinci dereceden yaklaşımı olduğunu gösteriyor. Giriş, IV-C, IV-D ve Tartışma'daki MC-LAMBDA geçişlerine atıflar eklendi; C-LAMBDA/MC-LAMBDA'nın "elipsoid içinde arama" diye anlatılması düzeltildi.

## Sizin tamamlamanız gerekenler

1. Yazar adları, kurum ve e-posta (`\author`, `\thanks`). Hedef dergi IEEE TAES değilse `\markboth` satırını değiştirin.
2. `main.tex` içinde `% TODO:` ile başlayan 21 satır. Bunlar Word dosyasındaki yorumların karşılığıdır. Özetle:
   - **Kod:** tamsayı aralığı (−6 ve κσ_y payı) ile SD işaret kuralını kontrol edin, ardından Tablo IX'u ve geometri cümlelerini (Özet, IV-A, V) yeniden üretin.
   - **Veri:** Tablo IV'teki A₃/S₂ değeri; PRN, TLE, SGP4, uydu seçme kuralı ve R_EB; σ = 0 satırı; sapmanın simülasyona nasıl eklendiği; 0.938/0.873 ve 7.8 mm tutarsızlıkları.
   - **Yeni sonuç önerileri:** tutum açısı hatası (derece), rastgele tutum, P_s/P_f/P_u oranları, Tablo V yerine budama hunisi, zamanlama dağılımı (medyan, P99, en kötü değer).
   - **Karar:** ön-filtre 4σ yerine 4.74σ olsun mu; başlığın alternatifi; yapay zekâ beyanının güncellenmesi.
