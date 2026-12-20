function [candN, candB] = make_cands(y, sm, geo, cfg)
%MAKE_CANDS  Baz basina aday tamsayilar ve karsilik gelen baz vektorleri.
%   (eq:interval) sinirini ve uzunluk on-filtresini uygular.
%   y   : 3x3 tek farklar [cycle], satir = uydu, sutun = baz
%   sm  : faz gurultusu olcegi [m]
%   geo : .U (3x3 birim LOS, satir basina bir uydu), .Ngrid, .bound
%   cfg : .L, .lambda, .k_bound, .k_pre
%
%   NOT: gnss_sd_joint_ia.m ve gnss_comparisons.m hala kendi yerel
%   kopyalarini kullaniyor. Mevcut yeniden uretim turu bitince ikisi de buna
%   gecirilmeli; ayni formulun uc yerde durmasi istenmez.
candN = cell(1,3); candB = cell(1,3);
for k = 1:3
    frac = y(:,k) - floor(y(:,k));            % delta-phi in [0,1)
    C    = geo.Ngrid + frac;
    feas = all(abs(C) <= geo.bound + cfg.k_bound*sqrt(2)*sm/cfg.lambda, 1);
    C    = C(:,feas);
    Nk   = geo.Ngrid(:,feas);
    Bc   = geo.U \ (C*cfg.lambda);
    nb   = sqrt(sum(Bc.^2, 1));
    Bh   = Bc ./ nb;
    sn   = sqrt(2)*sm*sqrt(sum((geo.U' \ Bh).^2, 1));
    keep = abs(nb - cfg.L) < max(cfg.k_pre*sn, 1e-6);
    candN{k} = Nk(:,keep);
    candB{k} = Bc(:,keep);
end
end
