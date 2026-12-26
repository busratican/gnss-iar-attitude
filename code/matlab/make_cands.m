function [candN, candB] = make_cands(y, sm, geo, cfg)
%MAKE_CANDS  Candidate integers per baseline and the corresponding baseline vectors.
%   Applies the (eq:interval) bound and the length pre-filter.
%   y   : 3x3 single differences [cycles], row = satellite, column = baseline
%   sm  : phase noise scale [m]
%   geo : .U (3x3 unit LOS, one satellite per row), .Ngrid, .bound
%   cfg : .L, .lambda, .k_bound, .k_pre
%
%   Shared by gnss_sd_joint_ia.m and gen_sweep.m so that the same formula
%   is not duplicated.
%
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
