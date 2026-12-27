%% Joint single-difference integer ambiguity resolution with chi-square orthonormality test
% Single epoch, 4 antennas (A1 = origin), 3 GPS satellites, 3 baselines of length L.
% Single receiver with common oscillator (receiver clock cancels in SD).
%
% Method
%   1. Each baseline k has 3 unknown integers (one per satellite). Fractional
%      single-difference phases are measured; only candidates with |b_k| = L
%      (within a length pre-filter, see below) are kept.
%   2. Joint search over one candidate per baseline. For each triple
%      B = [b1 b2 b3], the orthonormality conditions are
%          g = vech(B'B/L^2 - I)           (6 conditions: 3 norms, 3 orthogonality)
%      With Jacobian J = dg/dvec(B) and baseline covariance Sigma (correlated,
%      because all baselines share antenna A1's phase noise), the statistic
%          T = g' * inv(J Sigma J') * g
%      is chi-square with 6 degrees of freedom for the true triple.
%   3. Accept a triple if T < chi2_6(1 - alpha). Among all triples the one with
%      smallest T is selected.
%
% Channel (hardware) bias study
%   Each antenna channel has a fixed phase delay. In the SD it appears as a
%   per-baseline offset (in cycles) that is the same for all satellites. Three
%   cases are simulated: no bias, uncalibrated bias (fixed or uniform random in
%   [0,1) cycles), and calibrated bias with a residual calibration error.
%
% Requires sat.mat (variables BE, ecefpos, s1e, s2e, s3e) in the working folder.
% Requires MATLAB R2017b or newer. Uses only base MATLAB functions.
% Note: simulation only. In real use, y comes from receiver measurements.

clear; clc;

%% ---- Paths ----
% The script lives in code/matlab/ and the data in code/data/; paths are
% resolved relative to the script's own location so that the data is found
% from whichever folder the script is run.
thisDir = fileparts(mfilename('fullpath'));
if isempty(thisDir), thisDir = pwd; end
dataDir = fullfile(thisDir, '..', 'data');
outDir  = fullfile(thisDir, '..', 'output');
if ~isfolder(dataDir), error('Data folder not found: %s', dataDir); end
% The script's own folder must also be on the path: orth_stat, pair_prune,
% pair_mask, make_cands and solve_epoch are separate files. Without this line
% an 'undefined function' error occurs when running from another folder.
addpath(thisDir);
addpath(dataDir);

% Scenario file. For the second (sensitivity) case use 'sat_median.mat',
% which gen_scenario_ephemeris.m produces with forcePRN = [5 17 22].
scenarioFile = 'sat.mat';


%% ---------------- Settings ----------------
cfg.L             = 1.0;                                % baseline length [m]
cfg.lambda        = 299792458/1575.42e6;  % GPS L1 wavelength [m]
cfg.sigma_list_mm = [0 1 2 3];                          % phase noise levels to sweep [mm]
cfg.sigma_bias_mm = 1;                                  % noise level for the bias study [mm]
cfg.N_mc          = 300;                                % epochs per case
cfg.k_pre         = [];                                 % asagida sqrt(cfg.thr) olarak set edilir
cfg.k_bound       = 4;                                  % integer-grid bound margin [SD-noise sigma]
cfg.alpha         = 0.001;                              % significance level of the chi-square test
cfg.dof           = 6;                                  % 3 norm + 3 orthogonality conditions
cfg.thr           = 2*gammaincinv(1 - cfg.alpha, cfg.dof/2);  % chi2_6 quantile (base MATLAB)
cfg.pairs         = [1 1; 1 2; 1 3; 2 2; 2 3; 3 3];     % indices of vech(.) entries
% Half-width of the length pre-filter. With kappa = sqrt(thr) the chain is
% LOSSLESS: a candidate whose length residual exceeds kappa*sigma already gives
% T > thr through one of the first three orthonormality conditions alone, so
% it would be rejected by the chi-square test anyway. The pre-filter therefore
% discards no acceptable candidate. The previous value was 4 (loss 6.33e-5
% of true candidates per epoch).
cfg.k_pre         = sqrt(cfg.thr);                      % = 4.7389, kayipsiz
cfg.seed          = 1;                                  % reset per case (reproducible)
cfg.dataDir       = '';                                 % asagida doldurulur

% Channel bias cases (bias in cycles, one value per baseline)
none_case = mkcase('ideal (no bias)',           'none',    zeros(3,1), false, 0);
cfg.bias_cases = [ ...
    none_case, ...
    mkcase('fixed 0.001 cyc, uncal.',           'fixed',   [0.001; -0.002; 0.0015], false, 0), ...
    mkcase('fixed 0.01 cyc, uncal.',            'fixed',   [0.01; -0.02; 0.015],    false, 0), ...
    mkcase('fixed 0.1 cyc, uncal.',             'fixed',   [0.1; -0.2; 0.15],       false, 0), ...
    mkcase('uniform [0,1) cyc, uncal.',         'uniform', zeros(3,1),              false, 0), ...
    mkcase('uniform, calibrated, res 0.01 cyc', 'uniform', zeros(3,1),              true,  0.01), ...
    mkcase('uniform, calibrated, res 0.001 cyc','uniform', zeros(3,1),              true,  0.001)];

%% ---------------- Geometry ----------------
cfg.dataDir = dataDir;
load(fullfile(dataDir,scenarioFile));                     % BE, ecefpos, s1e, s2e, s3e
geo.B0 = ecefpos(:);                      % receiver centre, ECEF [m] (assumed known)
S      = [s1e(:)'; s2e(:)'; s3e(:)'];     % satellite ECEF positions, one per row [m]
D      = S - geo.B0';                     % receiver-to-satellite vectors
geo.U  = D ./ vecnorm(D, 2, 2);           % unit LOS vectors, one per row (3x3)

% Simulation truth only: body -> ECEF rotation and antenna layout.
R_true      = BE';
Ab          = [zeros(3,1), cfg.L*eye(3)]; % A1 (origin), A2, A3, A4 in body frame
Ae          = geo.B0 + R_true*Ab;         % true ECEF antenna positions (3x4)
% Build the true baselines directly as L*R_true. Differencing ECEF positions
% (|B0| ~ 6.8e6 m, eps = 9.3e-10 m) left ||B'B - I|| ~ 6e-10 in the reference
% matrix, which raised the floor of the attitude-error metric from 1e-6 to
% 8e-4 deg and made the sigma = 0 row misleading. gen_sweep.m already did
% this.
geo.bl_true = cfg.L * R_true;             % true baselines, columns = b_1..b_3 [m]

% Exact (not linearised) total phases in cycles: phi(j,k) = |s_j - A_k| / lambda
geo.phi = zeros(3,4);
for k = 1:4
    geo.phi(:,k) = vecnorm(S - Ae(:,k)', 2, 2) / cfg.lambda;
end
% Single difference against antenna 1, sign convention y = U*b/lambda.
geo.y_true = -(geo.phi(:,2:4) - geo.phi(:,1));   % 3 satellites x 3 baselines [cycles]

%% ---------------- Candidate grid (from geometry, not from truth) ----------------
bound = cfg.L/cfg.lambda;                 % each |y_j| <= L/lambda
nmin  = floor(-bound) - 1;
nmax  = ceil(bound)  + 1;
[g1,g2,g3] = ndgrid(nmin:nmax, nmin:nmax, nmin:nmax);
geo.Ngrid = [g1(:)'; g2(:)'; g3(:)'];     % 3 x M integer grid
geo.bound = bound;

%% ---------------- Sweep over noise levels (no channel bias) ----------------
res = cell(numel(cfg.sigma_list_mm), 1);
for i = 1:numel(cfg.sigma_list_mm)
    fprintf('Running sigma = %g mm ...\n', cfg.sigma_list_mm(i));
    res{i} = run_case(cfg.sigma_list_mm(i), none_case, cfg, geo);
end

%% ---------------- Report: noise sweep ----------------
fprintf('\n=== Joint SD IAR, N = %d epochs per level, seed = %d ===\n', cfg.N_mc, cfg.seed);
fprintf('Chi2 threshold (dof %d, alpha = %g): %.2f   [reference for true T: mean 6.00, 99%% 16.81]\n\n', ...
    cfg.dof, cfg.alpha, cfg.thr);
fprintf('%6s | %7s %7s %7s | %7s %7s | %8s %8s %8s\n', ...
    'sigma', 'truthIn', 'correct', 'unique', 'T_mean', 'T_p99', 'RMSE', 'median', 'P95');
for i = 1:numel(res)
    r = res{i};
    fprintf('%4g mm | %7.3f %7.3f %7.3f | %7.2f %7.2f | %6.3f mm %6.3f mm %6.3f mm\n', ...
        r.sigma_mm, r.truth_in, r.correct, r.unique, r.T_mean, r.T_p99, ...
        r.rmse_mm, r.median_mm, r.p95_mm);
end
fprintf(['\n%6s | %7s %7s %9s | %9s %9s | %9s\n'], ...
    'sigma', 'P_s', 'P_f', 'P_f silent', 'ang med', 'ang P95', 'T2 med');
for i = 1:numel(res)
    r = res{i};
    fprintf('%4g mm | %7.4f %7.4f %9.4f | %7.3f deg %7.3f deg | %9.2f\n', ...
        r.sigma_mm, r.P_s, r.P_f, r.P_f_silent, ...
        r.ang_median_deg, r.ang_p95_deg, r.T2_median);
end

fprintf('\n%6s | %9s %10s %10s %10s\n', ...
    'sigma', 'n_correct', 'RMSE|correct', 'med|correct', 'P95|correct');
for i = 1:numel(res)
    r = res{i};
    fprintf('%4g mm | %9d %7.3f mm %7.3f mm %7.3f mm\n', ...
        r.sigma_mm, r.n_correct_used, ...
        r.rmse_correct_mm, r.median_correct_mm, r.p95_correct_mm);
end
fprintf(['The RMSE above covers correctly fixed epochs only. The pooled RMSE\n' ...
         '(first table) is inflated by the ~1-wavelength error of wrong fixes.\n']);

fprintf(['P_s + P_f + P_u = 1. "P_f silent" = wrong fix AND a single admissible\n' ...
         'triple, i.e. the method has no competitor to warn it.\n' ...
         'T2 = T of the closest competitor of the selected triple (separability).\n']);

fprintf('\nMean candidates per baseline (after %.4f-sigma pre-filter):\n', cfg.k_pre);
for i = 1:numel(res)
    fprintf('  sigma %g mm: %s\n', res{i}.sigma_mm, mat2str(res{i}.mean_cands, 3));
end

%% ---------------- Filter audit (per stage) ----------------
% Shows how many candidates survive each stage and whether the true triple survives.
fprintf('\n=== Filter audit ===\n');
fprintf('Expected P(true triple passes chi2) = 1 - alpha = %.4f\n', 1 - cfg.alpha);
for i = 1:numel(res)
    a = res{i}.audit;
    fprintf('\nsigma %g mm\n', res{i}.sigma_mm);
    fprintf('  feasible grid points per baseline (mean) : %s\n', mat2str(a.grid_mean, 4));
    fprintf('  kept by length pre-filter (mean)         : %s\n', mat2str(a.len_mean, 4));
    fprintf('  truth inside feasible grid (rate)        : %s\n', mat2str(a.truth_grid_rate, 4));
    fprintf('  truth kept by length pre-filter (rate)   : %s\n', mat2str(a.truth_len_rate, 4));
    fprintf('  joint triples enumerated (mean)          : %.1f\n', a.triples_mean);
    fprintf('  rejected by det < 0 (mean)               : %.1f\n', a.det_mean);
    fprintf('  skipped by rcond < 1e-10 (mean)          : %.2f\n', a.rcond_mean);
    fprintf('  admissible triples, T < thr (mean)       : %.2f\n', a.admiss_mean);
    fprintf('  P(exactly one admissible triple)         : %.3f\n', a.admiss_eq1);
    fprintf('  P(true triple passes chi2)               : %.4f\n', a.truth_chi_pass);
    fprintf('  failed epochs                            : %d\n', a.n_fail);
end

% Noise-free sanity check: the pipeline must recover the truth exactly.
r0 = res{cfg.sigma_list_mm == 0};
if r0.correct < 1
    warning('Noise-free check FAILED: correct = %.3f (expected 1.000). Do not trust noisy results.', r0.correct);
else
    fprintf('\nNoise-free check passed (correct = 1.000).\n');
end

%% ---------------- Channel bias study ----------------
fprintf('\n=== Channel bias study, sigma = %g mm, N = %d epochs per case ===\n', ...
    cfg.sigma_bias_mm, cfg.N_mc);
fprintf('%-34s | %9s %9s %10s %9s\n', 'case', 'median', 'P95', 'P(err<5mm)', 'correct');
biasRes = cell(numel(cfg.bias_cases), 1);
for c = 1:numel(cfg.bias_cases)
    bc = cfg.bias_cases(c);
    rb = run_case(cfg.sigma_bias_mm, bc, cfg, geo);
    biasRes{c} = rb;
    fprintf('%-34s | %6.2f mm %6.2f mm %10.3f %9.3f\n', ...
        bc.name, rb.median_mm, rb.p95_mm, rb.frac_under_5mm, rb.correct);
end
fprintf('Note: "correct" is defined against the bias-free integers, so it is ~0 for uncalibrated cases by construction.\n');

%% ---------------- Save full-precision results ----------------
% The table values are read from this file; they are rounded only when they
% enter the paper. The console output is rounded and therefore not sufficient.
if ~isfolder(outDir), mkdir(outDir); end
prov = struct('scenarioFile', scenarioFile, 'run_date', datestr(now, 31), ...
              'matlab_ver', version());
save(fullfile(outDir, 'joint_ia_results.mat'), 'res', 'biasRes', 'cfg', 'prov', '-v7');
fprintf('\nResults saved: %s\n', fullfile(outDir, 'joint_ia_results.mat'));

%% ======================================================================
function r = run_case(sigma_mm, bcase, cfg, geo)
% One noise level and one channel-bias case: Monte Carlo over epochs.
L       = cfg.L;
lambda  = cfg.lambda;
sig_phi = sigma_mm*1e-3/lambda;           % per-antenna phase noise [cycles]
sm      = max(sigma_mm, 1e-4)*1e-3;       % covariance scale [m]; floor avoids singular Sigma at sigma = 0
rng(cfg.seed);                            % same random stream for each case
% Cross-check option: if noise_s<sigma>.mat exists (variable E, 3x4xN, standard normal),
% use it instead of randn so that MATLAB and Python see identical noise.
noiseFile = fullfile(cfg.dataDir, sprintf('noise_s%g.mat', sigma_mm));
if isfile(noiseFile)
    tmpE = load(noiseFile); E = tmpE.E;
else
    E = [];
end

% Covariance of stacked baselines [b1; b2; b3] = sm^2 * SigN, with
% SigN = kron([2 1 1; 1 2 1; 1 1 2], P) and P = U^-1 U^-T (unit scale).
% Baselines share antenna A1, so Cov(b_k, b_l) = sm^2 (1 + delta_kl) P.
Ui   = inv(geo.U);
P    = Ui*Ui';
SigN = kron([2 1 1; 1 2 1; 1 1 2], P);            % 9 x 9, unit scale

n_truth_in = 0; n_correct = 0; n_failed = 0; n_unique = 0;
n_uniq_wrong = 0;          % a single admissible triple exists but is WRONG (silent failure)
corr_all = false(0);        % per epoch: was the fix correct
T_truth    = [];
T_second   = [];           % T of the closest competitor of the selected triple (separability)
err_mm_all = [];
ang_deg_all = [];          % attitude error, degrees
cand_count = zeros(cfg.N_mc, 3);
% Filter audit counters (do not change the random stream)
grid_count = zeros(cfg.N_mc, 3);   % feasible grid points per baseline
len_count  = zeros(cfg.N_mc, 3);   % kept by length pre-filter per baseline
truth_grid = zeros(cfg.N_mc, 3);   % truth inside feasible grid (0/1)
truth_len  = zeros(cfg.N_mc, 3);   % truth kept by length pre-filter (0/1)
n_tr_all   = zeros(cfg.N_mc, 1);   % joint triples enumerated
n_det_all  = zeros(cfg.N_mc, 1);   % rejected by det(B) < 0
n_rc_all   = zeros(cfg.N_mc, 1);   % skipped by rcond(Sn) < 1e-10
n_adm_all  = zeros(cfg.N_mc, 1);   % admissible triples (T < threshold)

for mc = 1:cfg.N_mc
    % Channel bias for this epoch (cycles, one per baseline)
    bias = draw_bias(bcase)';                     % 1 x 3

    % Simulated measurement: noise on every satellite-antenna phase, then single differences
    if isempty(E)
        ph = geo.phi + sig_phi*randn(3,4);        % cycles
    else
        ph = geo.phi + sig_phi*E(:,:,mc);         % shared noise (cross-check)
    end
    y  = -(ph(:,2:4) - ph(:,1)) + bias;           % observed SD includes channel bias
    if bcase.calibrated
        % Calibration removes the bias up to a residual calibration error
        y = y - bias + bcase.cal_res*randn(1,3);
    end

    candN    = cell(1,3);
    candB    = cell(1,3);
    truthDec = zeros(3,3);
    for k = 1:3
        frac = y(:,k) - floor(y(:,k));            % measured fractional part only
        % Scoring only: the integer that places n + frac close to the bias-free true phase
        truthDec(:,k) = round(geo.y_true(:,k) - frac);

        C    = geo.Ngrid + frac;                  % candidate cycle vectors (3 x M)
        feas = all(abs(C) <= geo.bound + cfg.k_bound*sqrt(2)*sm/cfg.lambda, 1);   % geometric bound + noise margin
        C    = C(:,feas);
        Nk   = geo.Ngrid(:,feas);
        grid_count(mc,k) = nnz(feas);
        truth_grid(mc,k) = any(all(Nk == truthDec(:,k), 1));

        Bc   = geo.U \ (C*lambda);                % candidate baselines, 3 x M'
        nb   = vecnorm(Bc, 2, 1);
        Bh   = Bc ./ nb;
        sn   = sqrt(2)*sm*vecnorm(geo.U' \ Bh, 2, 1);   % marginal std of |b_k| (var = 2 sm^2 ||U^-T bh||^2)
        keep = abs(nb - L) < max(cfg.k_pre*sn, 1e-6);  % 1 um floor for the noise-free case

        candN{k} = Nk(:,keep);
        candB{k} = Bc(:,keep);
        cand_count(mc,k) = nnz(keep);
        len_count(mc,k)  = nnz(keep);
        truth_len(mc,k)  = any(all(Nk(:,keep) == truthDec(:,k), 1));
    end

    if any(cand_count(mc,:) == 0)
        n_failed = n_failed + 1;
        continue
    end

    % Is the bias-free true integer triple inside every per-baseline candidate list?
    in_all = true;
    idxT   = zeros(1,3);
    for k = 1:3
        m = find(all(candN{k} == truthDec(:,k), 1), 1);
        if isempty(m)
            in_all = false;
        else
            idxT(k) = m;
        end
    end
    if in_all
        n_truth_in = n_truth_in + 1;
    end

    % Joint chi-square test over all candidate triples
    bestT = inf; secondT = inf; bi = [0 0 0]; n_pass = 0;
    ntr = 0; ndet = 0; nrc = 0;
    for i1 = 1:size(candB{1},2)
        for i2 = 1:size(candB{2},2)
            for i3 = 1:size(candB{3},2)
                B = [candB{1}(:,i1), candB{2}(:,i2), candB{3}(:,i3)];
                ntr = ntr + 1;
                if det(B) < 0                     % reflections are not attitude matrices
                    ndet = ndet + 1;
                    continue
                end
                [g, J] = orth_stat(B, L, cfg.pairs);
                Sn     = J*SigN*J';
                if rcond(Sn) < 1e-10              % degenerate triple: not identifiable, skip
                    nrc = nrc + 1;
                    continue
                end
                T      = (g' * (Sn \ g)) / sm^2; % T = g' (sm^2 Sn)^-1 g
                if T < bestT
                    secondT = bestT; bestT = T; bi = [i1 i2 i3];
                elseif T < secondT
                    secondT = T;
                end
                if T < cfg.thr
                    n_pass = n_pass + 1;
                end
            end
        end
    end

    n_tr_all(mc)  = ntr;
    n_det_all(mc) = ndet;
    n_rc_all(mc)  = nrc;
    n_adm_all(mc) = n_pass;
    if bi(1) == 0                                 % no admissible triple
        n_failed = n_failed + 1;
        continue
    end
    if n_pass == 1
        n_unique = n_unique + 1;
    end

    % Calibration: statistic of the true triple (should follow chi2_6 when no bias is present)
    if in_all
        Bt = [candB{1}(:,idxT(1)), candB{2}(:,idxT(2)), candB{3}(:,idxT(3))];
        [gt, Jt] = orth_stat(Bt, L, cfg.pairs);
        Snt = Jt*SigN*Jt';
        if rcond(Snt) >= 1e-10
            T_truth(end+1) = (gt' * (Snt \ gt)) / sm^2; %#ok<AGROW>
        end
    end

    % Result: error for every epoch, correctness against the bias-free integers
    est_N = [candN{1}(:,bi(1)), candN{2}(:,bi(2)), candN{3}(:,bi(3))];
    est_B = [candB{1}(:,bi(1)), candB{2}(:,bi(2)), candB{3}(:,bi(3))];
    err_mm_all(end+1) = sqrt(mean(sum((est_B - geo.bl_true).^2, 1)))*1000; %#ok<AGROW>
    T_second(end+1) = secondT; %#ok<AGROW>

    isCorrect = all(est_N(:) == truthDec(:));
    corr_all(end+1) = isCorrect; %#ok<AGROW>
    if isCorrect
        n_correct = n_correct + 1;
    elseif n_pass == 1
        % A single candidate was accepted and is WRONG: the method has no second
        % candidate to warn it. Without redundancy this cannot be detected from the observations.
        n_uniq_wrong = n_uniq_wrong + 1;
    end

    % Attitude error (deg). The selected baseline matrix is projected onto SO(3),
    % then the angle to the true rotation: theta = acos((tr(R'*Rhat)-1)/2).
    Rtrue = geo.bl_true / L;
    [Uu, ~, Vv] = svd(est_B / L);
    Rh = Uu*Vv';
    if det(Rh) < 0
        Uu(:,3) = -Uu(:,3);
        Rh = Uu*Vv';
    end
    % Attitude angle: acos((tr-1)/2) is ill-conditioned for small angles (returns
    % exactly zero for 1e-7 deg). The identity ||R - Rh||_F = 2*sqrt(2)*sin(theta/2)
    % is used instead, which is stable; for large angles the two agree.
    ang_deg_all(end+1) = 2*asind(min(1, norm(Rtrue - Rh, 'fro')/(2*sqrt(2)))); %#ok<AGROW>
end

N = cfg.N_mc;
r.sigma_mm   = sigma_mm;
r.truth_in   = n_truth_in / N;
r.correct    = n_correct / N;
r.unique     = n_unique / N;
% Decomposition P_s + P_f + P_u = 1 (correct fix / wrong fix / unresolved)
r.P_s        = n_correct / N;
r.P_u        = n_failed  / N;
r.P_f        = 1 - r.P_s - r.P_u;
r.P_f_silent = n_uniq_wrong / N;   % wrong and the only candidate: silent failure
r.mean_cands = mean(cand_count, 1);
r.n_failed   = n_failed;

% Filter audit summary
a = struct();
a.grid_mean       = mean(grid_count, 1);
a.len_mean        = mean(len_count, 1);
a.truth_grid_rate = mean(truth_grid, 1);
a.truth_len_rate  = mean(truth_len, 1);
a.triples_mean    = mean(n_tr_all);
a.det_mean        = mean(n_det_all);
a.rcond_mean      = mean(n_rc_all);
a.admiss_mean     = mean(n_adm_all);
a.admiss_eq1      = mean(n_adm_all == 1);
a.n_fail          = n_failed;
if isempty(T_truth)
    a.truth_chi_pass = NaN;
else
    a.truth_chi_pass = mean(T_truth < cfg.thr);
end
r.audit = a;

if isempty(T_truth)
    r.T_mean = NaN; r.T_p99 = NaN;
else
    r.T_mean = mean(T_truth);
    v = sort(T_truth);
    r.T_p99  = v(ceil(0.99*numel(v)));
end

if isempty(ang_deg_all)
    r.ang_median_deg = NaN; r.ang_p95_deg = NaN;
else
    r.ang_median_deg = median(ang_deg_all);
    va = sort(ang_deg_all);
    r.ang_p95_deg = va(ceil(0.95*numel(va)));
end
% NOTE: T_second may be non-empty but entirely Inf (at sigma = 0 usually a
% single candidate remains, with no competitor). An emptiness check after
% filtering is required; a direct median(...) errors in Octave.
T2v = T_second(isfinite(T_second));
if isempty(T2v)
    r.T2_median = NaN;
else
    r.T2_median = median(T2v);
end
if isempty(err_mm_all)
    r.rmse_mm = NaN; r.median_mm = NaN; r.p95_mm = NaN; r.frac_under_5mm = NaN;
else
    r.rmse_mm   = sqrt(mean(err_mm_all.^2));
    r.median_mm = median(err_mm_all);
    v = sort(err_mm_all);
    r.p95_mm    = v(ceil(0.95*numel(v)));
    r.frac_under_5mm = mean(err_mm_all < 5);

    % Correctly fixed epochs only. A wrong fix gives an error of ~1 wavelength,
    % so a pooled RMSE is dominated by the wrong fixes and can be ten times the
    % median; the paper reports this conditional value.
    ok = corr_all(:)' & isfinite(err_mm_all);
    r.n_correct_used = sum(ok);
    if any(ok)
        ec = err_mm_all(ok);
        r.rmse_correct_mm   = sqrt(mean(ec.^2));
        r.median_correct_mm = median(ec);
        vc = sort(ec);
        r.p95_correct_mm    = vc(ceil(0.95*numel(vc)));
    else
        r.rmse_correct_mm   = NaN;
        r.median_correct_mm = NaN;
        r.p95_correct_mm    = NaN;
    end
end
end

%% ======================================================================
function c = mkcase(name, mode, fixed, calibrated, cal_res)
% Channel bias case descriptor.
%   mode       : 'none' | 'fixed' | 'uniform' (uniform in [0,1) cycles per baseline)
%   fixed      : 3x1 bias in cycles (used when mode = 'fixed')
%   calibrated : true if the bias is removed up to a residual
%   cal_res    : 1-sigma calibration residual [cycles]
c = struct('name', name, 'mode', mode, 'fixed', fixed(:), ...
           'calibrated', calibrated, 'cal_res', cal_res);
end

%% ======================================================================
function b = draw_bias(bc)
% Channel bias vector [cycles] for one epoch.
switch bc.mode
    case 'none'
        b = zeros(3,1);
    case 'fixed'
        b = bc.fixed;
    case 'uniform'
        b = rand(3,1);
    otherwise
        error('Unknown bias mode: %s', bc.mode);
end
end
