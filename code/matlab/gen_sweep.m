%% Synthetic geometry sweep (Table IV and Fig. 2); optional chi-square tail study (Part A)
%
% Part B generates 60 synthetic geometries and runs 100 epochs each at
% sigma_m = 2 mm; it is the source of Table IV and of the data behind Fig. 2.
% Part A is a long-run chi-square tail study on the ISS geometry that is not
% used in the paper and is skipped by default (run_tail = false).
%
% Speed: pair pruning (Proposition 1) is LOSSLESS and is therefore used. The
% result equals that of the exhaustive search; the number of triples per epoch
% falls from ~2e4 to ~1-10, which is what makes the sweep practical.
%
% Requires: code/data/sat.mat (produced by gen_scenario_ephemeris.m)
% Writes  : code/output/sweep_results.mat (and noise_tail.mat if Part A runs)

clear; clc;

%% ---- Paths ----
thisDir = fileparts(mfilename('fullpath'));
if isempty(thisDir), thisDir = pwd; end
dataDir = fullfile(thisDir, '..', 'data');
outDir  = fullfile(thisDir, '..', 'output');
addpath(thisDir); addpath(dataDir);
if ~isfolder(outDir), mkdir(outDir); end
scenarioFile = 'sat.mat';

%% ---- Settings ----
cfg.L          = 1.0;
cfg.lambda     = 299792458/1575.42e6;
cfg.alpha      = 0.001;
cfg.dof        = 6;
cfg.thr        = 2*gammaincinv(1 - cfg.alpha, cfg.dof/2);   % 22.4577
cfg.k_pre      = sqrt(cfg.thr);                             % 4.7390, kayipsiz
cfg.k_bound    = 4;
cfg.pairs      = [1 1; 1 2; 1 3; 2 2; 2 3; 3 3];
cfg.Pm         = [2 1 1; 1 2 1; 1 1 2];
cfg.alpha_pair = 1e-6;
cfg.thr_pair   = 2*gammaincinv(1 - cfg.alpha_pair, 1/2);    % 23.928
cfg.seed       = 1;

% Part A (chi-square tail) is not in the paper: with N = 2000 it cannot resolve
% rates below 1e-3, i.e. it cannot measure what it claims to measure. It is
% skipped by default; set true to reproduce it.
cfg.run_tail      = false;

cfg.N_tail        = 2000;        % Part A only (run_tail = true)
cfg.sigma_tail_mm = [1 2 3];
cfg.n_geom        = 30;          % geometries per mask (Part B)
cfg.masks_deg     = [0 10];
cfg.N_geom_ep     = 100;
cfg.sigma_geom_mm = 2;

rng(cfg.seed);

%% ---- Grid (shared by both parts) ----
bound = cfg.L/cfg.lambda;
g1 = floor(-bound)-1 : ceil(bound)+1;
[G1,G2,G3] = ndgrid(g1,g1,g1);
Ngrid = [G1(:)'; G2(:)'; G3(:)'];

%% ======================================================================
%% PART A - chi-square tail on the ISS geometry, N = 2000   (default: SKIPPED)
%% ======================================================================
tailRes = struct([]);
if cfg.run_tail
S = load(fullfile(dataDir, scenarioFile));
geoA.B0 = S.ecefpos(:);
Sp = [S.s1e(:)'; S.s2e(:)'; S.s3e(:)'];
D  = Sp - geoA.B0';
geoA.U     = D ./ sqrt(sum(D.^2,2));
geoA.Ngrid = Ngrid;
geoA.bound = bound;
R_true = S.BE';
geoA.bl_true = cfg.L*R_true;
Ae = geoA.B0 + R_true*[zeros(3,1), cfg.L*eye(3)];
phi = zeros(3,4);
for k = 1:4
    phi(:,k) = sqrt(sum((Sp - Ae(:,k)').^2, 2)) / cfg.lambda;
end
y_true_A = -(phi(:,2:4) - phi(:,1));          % y_jk = phi_1j - phi_(k+1),j

P   = inv(geoA.U)*inv(geoA.U)';
dopA = sqrt(trace(inv(geoA.U'*geoA.U)));
fprintf('Part A: ISS geometry, PRN %s, DOP_b = %.4f\n', ...
        mat2str(S.sat_prn(:)'), dopA);

% Noise: a NEW file for N=2000. The existing noise_s*.mat (N=300) is NOT modified.
E_tail = randn(3, 4, cfg.N_tail);
save(fullfile(outDir,'noise_tail.mat'), 'E_tail', '-v7');

tailRes = struct([]);
for si = 1:numel(cfg.sigma_tail_mm)
    sig = cfg.sigma_tail_mm(si);
    sm  = sig*1e-3;
    sph = sm/cfg.lambda;
    SigN = kron(cfg.Pm, P);
    S6 = cell(3,3);
    for a = 1:3, for b = a+1:3
        ix = [3*a-2:3*a, 3*b-2:3*b];
        S6{a,b} = sm^2*SigN(ix,ix);
    end, end

    nC=0; nU=0; nF=0; nUW=0; Tt=[]; er=[]; an=[];
    for mc = 1:cfg.N_tail
        ph = phi + sph*E_tail(:,:,mc);
        y  = -(ph(:,2:4) - ph(:,1));
        truthN = round(y_true_A - (y - floor(y)));
        o = solve_epoch(y, geoA, cfg, sm, SigN, S6, truthN);
        if ~o.ok, nF = nF + 1; continue; end
        nC = nC + o.correct;
        nU = nU + (o.nPass == 1);
        nUW = nUW + (~o.correct && o.nPass == 1);
        if isfinite(o.T_truth), Tt(end+1) = o.T_truth; end %#ok<AGROW>
        er(end+1) = o.err_mm;  %#ok<AGROW>
        an(end+1) = o.ang_deg; %#ok<AGROW>
        if mod(mc, 500) == 0
            fprintf('  sigma %d mm: %d/%d\n', sig, mc, cfg.N_tail);
        end
    end
    v = sort(Tt); ve = sort(er);
    t = struct('sigma_mm', sig, 'N', cfg.N_tail, ...
        'P_s', nC/cfg.N_tail, 'P_u', nF/cfg.N_tail, ...
        'P_f', 1 - nC/cfg.N_tail - nF/cfg.N_tail, ...
        'P_f_silent', nUW/cfg.N_tail, 'unique', nU/cfg.N_tail, ...
        'T_mean', mean(Tt), 'T_p99', v(ceil(0.99*numel(v))), ...
        'T_frac_above_thr', mean(Tt > cfg.thr), ...
        'median_mm', median(er), 'p95_mm', ve(ceil(0.95*numel(ve))), ...
        'ang_median_deg', median(an));
    if isempty(tailRes), tailRes = t; else, tailRes(end+1) = t; end %#ok<AGROW>
end

fprintf('\n=== Part A: N = %d, ISS geometry ===\n', cfg.N_tail);
fprintf('%6s | %7s %7s %7s %10s | %7s %7s %9s | %9s\n', ...
        'sigma','P_s','P_f','unique','P_f silent','T_mean','T_p99','T>thr','med err');
for t = tailRes
    fprintf('%4d mm | %7.4f %7.4f %7.4f %10.4f | %7.2f %7.2f %9.4f | %6.3f mm\n', ...
        t.sigma_mm, t.P_s, t.P_f, t.unique, t.P_f_silent, ...
        t.T_mean, t.T_p99, t.T_frac_above_thr, t.median_mm);
end
fprintf('Referans: chi2_6 ortalama 6.00, %%99 kuantil 16.81, P(T>%.2f) = %g\n', ...
        cfg.thr, cfg.alpha);
else
    fprintf('Part A skipped (cfg.run_tail = false); it is not used in the paper.\n');
end

%% ======================================================================
%% PART B - synthetic geometry sweep (Table IV, Fig. 2)
%% ======================================================================
sm  = cfg.sigma_geom_mm*1e-3;
sph = sm/cfg.lambda;
geomRes = struct([]);
for mi = 1:numel(cfg.masks_deg)
    mask = cfg.masks_deg(mi);
    rows = zeros(cfg.n_geom, 5);          % [dop correct unique med_mm ang_med]
    Ustore = zeros(3,3,cfg.n_geom);       % generated geometries (for reproduction)
    Rstore = zeros(3,3,cfg.n_geom);
    g = 0; tries = 0;
    while g < cfg.n_geom
        tries = tries + 1;
        if tries > 100*cfg.n_geom, error('Could not generate geometry.'); end
        smk = sind(mask);
        el  = asind(smk + (1-smk)*rand(3,1));
        az  = 360*rand(3,1);
        Ug  = [cosd(el).*sind(az), cosd(el).*cosd(az), sind(el)];
        sv  = svd(Ug);
        if min(sv) < 1e-3, continue; end            % es duzlemli, atla
        g = g + 1;

        geoB.U = Ug; geoB.Ngrid = Ngrid; geoB.bound = bound;
        Rg = qr_rot();
        Ustore(:,:,g) = Ug; Rstore(:,:,g) = Rg;
        geoB.bl_true = cfg.L*Rg;
        y_true = (Ug*geoB.bl_true)/cfg.lambda;

        Pg = inv(Ug)*inv(Ug)';
        SigN = kron(cfg.Pm, Pg);
        S6 = cell(3,3);
        for a = 1:3, for b = a+1:3
            ix = [3*a-2:3*a, 3*b-2:3*b];
            S6{a,b} = sm^2*SigN(ix,ix);
        end, end

        nC=0; nU=0; er=[]; an=[];
        for ep = 1:cfg.N_geom_ep
            % Noise is generated per antenna and the single differences are
            % formed from it. Adding independent noise to the SDs directly would
            % be WRONG: the three baselines share antenna A1, so the SD noises
            % are correlated (Cov = sigma^2 (1 + delta_kl)), and the solver's
            % SigN = kron(Pm, P) assumes exactly that. Independent noise would
            % take the chi-square statistic out of calibration.
            e = sph*randn(3,4);
            y = y_true + (e(:,1) - e(:,2:4));
            truthN = round(y_true - (y - floor(y)));
            o = solve_epoch(y, geoB, cfg, sm, SigN, S6, truthN);
            if ~o.ok, continue; end
            nC = nC + o.correct; nU = nU + (o.nPass == 1);
            er(end+1) = o.err_mm;  %#ok<AGROW>
            an(end+1) = o.ang_deg; %#ok<AGROW>
        end
        rows(g,:) = [sqrt(sum(1./sv.^2)), nC/cfg.N_geom_ep, nU/cfg.N_geom_ep, ...
                     median(er), median(an)];
        fprintf('  mask %d deg, geometry %d/%d: DOP %.2f, correct %.2f\n', ...
                mask, g, cfg.n_geom, rows(g,1), rows(g,2));
    end
    cc = corrcoef(rows(:,1), rows(:,4));
    gr = struct('mask_deg', mask, 'n_geom', cfg.n_geom, 'rows', rows, ...
        'dop_min', min(rows(:,1)), 'dop_max', max(rows(:,1)), ...
        'correct_median', median(rows(:,2)), 'correct_mean', mean(rows(:,2)), ...
        'correct_min', min(rows(:,2)), 'unique_median', median(rows(:,3)), ...
        'err_median', median(rows(:,4)), 'err_p95', prctile_(rows(:,4),95), ...
        'ang_median', median(rows(:,5)), 'corr_dop_err', cc(1,2), ...
        'n_below_09', sum(rows(:,2) < 0.9), 'U', Ustore, 'R', Rstore);
    if isempty(geomRes), geomRes = gr; else, geomRes(end+1) = gr; end %#ok<AGROW>
end

fprintf('\n=== Geometry sweep: %d geometries/mask, %d epochs, sigma = %d mm ===\n', ...
        cfg.n_geom, cfg.N_geom_ep, cfg.sigma_geom_mm);
fprintf('%6s | %12s | %7s %7s %7s | %7s | %9s %8s | %6s\n', ...
        'mask','DOP_b range','med','mean','min','unique','med err','med ang','<0.9');
for r = geomRes
    fprintf('%4d d | %5.2f - %5.2f | %7.3f %7.3f %7.3f | %7.3f | %6.2f mm %6.3f d | %4d/%d\n', ...
        r.mask_deg, r.dop_min, r.dop_max, r.correct_median, r.correct_mean, ...
        r.correct_min, r.unique_median, r.err_median, r.ang_median, ...
        r.n_below_09, r.n_geom);
end
for r = geomRes
    fprintf('mask %d deg: correlation of DOP_b with median error = %.4f\n', ...
            r.mask_deg, r.corr_dop_err);
end

save(fullfile(outDir,'sweep_results.mat'), 'tailRes', 'geomRes', 'cfg', '-v7');
fprintf('\ncode/output/sweep_results.mat saved.\n');

%% ======================================================================
function R = qr_rot()
%QR_ROT  Haar-uniform random rotation (det = +1).
A = randn(3,3);
[Q, Rr] = qr(A);
Q = Q*diag(sign(diag(Rr)));
if det(Q) < 0, Q = Q*diag([1 1 -1]); end
R = Q;
end

function p = prctile_(x, q)
%PRCTILE_  Percentile without the Statistics Toolbox.
v = sort(x(:));
p = v(max(1, ceil(q/100*numel(v))));
end
