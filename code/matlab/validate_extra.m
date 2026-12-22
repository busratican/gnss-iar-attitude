function [Tv, dofv, r] = validate_extra(Bc, Uex, dphi_ex, sm, cfg)
%VALIDATE_EXTRA  m > 3 dogrulama istatistigi.
%
%   Uc uydulu alt kumede tamsayilar sabitlendikten sonra elde edilen aday baz
%   matrisi Bc, kalan m-3 uydunun gozlemleriyle sinanir. Bu uydularin
%   tamsayilari BILINMIYOR; sinanan sey, ongorulen tek farkin bir tamsayi
%   artı gozlenen kesire ne kadar yakin oldugu.
%
%   Girdi:
%     Bc      : 3x3 aday baz matrisi [m], sutunlar b_1..b_3
%     Uex     : (m-3) x 3, kalan uydularin birim LOS vektorleri (satir basina bir uydu)
%     dphi_ex : (m-3) x 3, o uydularin gozlenen tek fark kesirleri [cevrim]
%     sm      : faz gurultusu [m] (anten basina)
%     cfg     : .lambda, .U3inv (3 uydulu alt kumenin U'sunun tersi), .Pm
%
%   Cikti:
%     Tv   : dogrulama istatistigi
%     dofv : 3*(m-3)
%     r    : (m-3) x 3 artiklar [cevrim], [-0.5, 0.5)
%
%   TURETIM
%   w_j = U3^-T u_j, W = [w_j^T] satirlari olmak uzere artik
%       r(:,k) = W E3(:,k) - E_ek(:,k),
%   dolayisiyla
%       Cov(r(:,k), r(:,l)) = sigma_phi^2 (1 + delta_kl) (W W^T + I)
%       Sigma_r = sigma_phi^2 * Pm (x) (W W^T + I)
%   ve dogru sabitlemede Tv ~ chi2(3(m-3)).
%
%   DEPODAKI DURUMU
%   Bu fonksiyon makaledeki Tablo VIII'i URETMIYOR. O tablo
%   code/python/mgt3_study.py ile uretildi (bagimsiz Python uygulamasi).
%   Burasi ayni istatistigin MATLAB karsiligi; boru hattina baglamak
%   isteyenler icin duruyor ve Python uygulamasina karsi dogrulandi:
%   ayni girdide Tv = 726.2135252332, bagil fark 6.8e-14.
%
%   Baglamak icin: gnss_sd_joint_ia.m'de aday kabul edildikten sonra cagirin,
%   Tv >= chi2inv(1-alpha, 3*(m-3)) ise adayi eleyin. Gereken alanlar
%   sat.mat'te var: vis_los, sel_in_vis.
%
%   Yanlis sabitlemede Bc bir dalga boyu olceginde kayar; u_j^T U3^-1 E
%   genelde tamsayi olmadigi icin artiklar [-0.5,0.5) uzerinde dagilir ve Tv
%   buyur. Sentetik denemede ayirt etme gucu: m=4'te %79, m=6'da %99.8,
%   m>=8'de %100 (sigma_m = 2 mm, alpha = 0.001).

mex  = size(Uex, 1);
dofv = 3*mex;
if mex == 0, Tv = 0; r = zeros(0,3); return; end

sig_phi = sm / cfg.lambda;                      % anten basina faz gurultusu [cevrim]
W = Uex * cfg.U3inv;                            % (m-3) x 3
d = (Uex * Bc) / cfg.lambda - dphi_ex;          % ongoru - gozlenen kesir
r = d - round(d);                               % [-0.5, 0.5)

M  = W*W' + eye(mex);
rv = r(:);                                      % sutun yiginimi: baz baz
Si = kron(inv(cfg.Pm), inv(M)) / sig_phi^2;
Tv = rv' * Si * rv;
end
