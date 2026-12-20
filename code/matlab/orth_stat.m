function [g, J] = orth_stat(B, L, pairs)
%ORTH_STAT  Ortonormallik artigi ve Jacobian'i.
%   g = vech(B'B/L^2 - I), 6 kosul: 3 uzunluk (kosegen), 3 diklik (kosegen disi).
%   J = dg/dvec([b1; b2; b3]), 6x9.
%
%   Bu fonksiyon gnss_sd_joint_ia.m, gnss_comparisons.m ve gen_sweep.m
%   tarafindan ORTAK kullanilir. Daha once her birinde ayri kopyasi vardi;
%   ayni formulun birden fazla yerde durmasi sapma riski tasiyordu.
g = zeros(6,1);
J = zeros(6,9);
for r = 1:6
    i = pairs(r,1);
    j = pairs(r,2);
    g(r) = B(:,i)'*B(:,j)/L^2 - (i == j);
    if i == j
        J(r, 3*i-2:3*i) = 2*B(:,i)'/L^2;
    else
        J(r, 3*i-2:3*i) = B(:,j)'/L^2;
        J(r, 3*j-2:3*j) = B(:,i)'/L^2;
    end
end
end
