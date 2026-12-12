# Eksik: Python uygulaması

Makaledeki iki tablonun üretici kodu bu depoda **yok**:

- **Tablo VIII** — N = 2000 ki-kare kuyruk çalışması. Yüklenen MATLAB
  betiklerinde `cfg.N_mc = 300` sabit.
- **Tablo IX** — 60 sentetik geometri (maske başına 30), geometri başına 100
  epok, `DOP_b` hesabı. Yüklenen dosyalarda LOS örnekleme ve `DOP_b` ifadesi
  hiç geçmiyor.

Makale bunları "the Python implementation"a atfediyor. Özetin "2000 deneme",
"%99.95 / %99.8", "%99.85–99.90" ve "0.97–0.995" iddiaları bu iki tabloya
dayanıyor; kod teslim edilmezse bu cümlelerin N=300 sonuçlarıyla yeniden
yazılması gerekir.
