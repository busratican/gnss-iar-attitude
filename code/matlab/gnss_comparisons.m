%% GNSS single-epoch, phase-only attitude: comparisons for the revised paper
% Experiments (same ISS geometry and shared noise files as the Python reference):
%   A. Paper method: full joint min-T, and the same with pairwise orthogonality pruning (time and triple counts)
%   B. Ablation: baseline-length-only ranking vs the DCM chi-square test
%   C. R-constrained cost rule (MC-LAMBDA cost without the float term) vs min-T
%   D. Monte Carlo ambiguity-PDF + LAMBDA-type search comparator (Sun et al. style), with no prior and +-5 deg prior
%
% Requires in the working folder:
%   sat.mat                      (variables BE, ecefpos, s1e, s2e, s3e)
%   noise_s1.mat, noise_s2.mat, noise_s3.mat   (variable E, 3 x 4 x 300, standard normal, shared noise)
% Uses only base MATLAB functions (no toolboxes). Tested with GNU Octave 8.4 as a stand-in.
%
% Conventions: y = U*b/lambda (cycles), b_k = L*R*e_k. Candidate integers N, C = N + frac.
% 9-vectors are row-major (satellite-major): vec9(M) = reshape(M.', 9, 1).
%
% Expected agreement with the Python reference (same noise):
%   A/B/C: identical integer selections (paper method vs R-cost) and correct rates
%   D: statistical agreement only (particles and prior noise come from a different RNG)

clear; clc;

%% ---- Yol kurulumu ----
% Betik code/matlab/ altinda, veri code/data/ altinda. Hangi klasorden
% calistirilirsa calistirilsin veriyi bulsun diye yollar betigin kendi
% konumuna gore cozuluyor.
thisDir = fileparts(mfilename('fullpath'));
if isempty(thisDir), thisDir = pwd; end
dataDir = fullfile(thisDir, '..', 'data');
outDir  = fullfile(thisDir, '..', 'output');
if ~isfolder(dataDir), error('Veri klasoru bulunamadi: %s', dataDir); end
addpath(dataDir);

% Senaryo dosyasi. Ikinci (duyarlilik) vakasi icin 'sat_median.mat' yapin;
% gen_scenario_ephemeris.m onu forcePRN = [5 17 22] ile uretir.
scenarioFile = 'sat.mat';


%% ---------------- Settings ----------------
cfg.L             = 1.0;                       % baseline length [m]
cfg.lambda        = 299792458/1575.42e6;       % GPS L1 wavelength [m]
cfg.sigma_list_mm = [1 2 3];                   % noise levels [mm]
cfg.N_mc          = 300;                       % epochs per noise level (paper method, comparisons)
cfg.k_pre         = 4;                         % length pre-filter half-width [sigma]
cfg.k_bound       = 4;                         % integer-grid bound margin [SD-noise sigma]
cfg.alpha         = 0.001;                     % chi-square test level
cfg.dof           = 6;
cfg.thr           = 2*gammaincinv(1 - cfg.alpha, cfg.dof/2);   % = 22.46
cfg.alpha_pair    = 1e-6;                      % pairwise orthogonality pruning level
cfg.thr_pair      = 2*gammaincinv(1 - cfg.alpha_pair, 1/2);    % chi2, 1 dof
cfg.pairs         = [1 1; 1 2; 1 3; 2 2; 2 3; 3 3];
cfg.Pm            = [2 1 1; 1 2 1; 1 1 2];     % correlation of SD noise across baselines
cfg.cost_full_sigmas = [1];                    % full-set R-cost check (slow); other levels use the pruned set
cfg.N_cost_full   = 20;                        % epochs for the full-set R-cost check
cfg.Ns            = 1000;                      % Monte Carlo particles (comparator D)
cfg.Nc            = 15;                        % integer candidates (comparator D)
cfg.prior_deg     = [NaN 5];                   % NaN = no prior (full range); 5 = +-5 deg around truth
cfg.N_sun         = 300;                       % epochs for comparator D
cfg.seed          = 1;

%% ---------------- Geometry (same as gnss_sd_joint_ia_v3_crosscheck.m) ----------------
load(fullfile(dataDir,scenarioFile));                     % BE, ecefpos, s1e, s2e, s3e
geo.B0 = ecefpos(:);
S      = [s1e(:)'; s2e(:)'; s3e(:)'];
D      = S - geo.B0';
geo.U  = D ./ sqrt(sum(D.^2, 2));              % unit LOS, one per row
R_true      = BE';
Ab          = [zeros(3,1), cfg.L*eye(3)];
Ae          = geo.B0 + R_true*Ab;
geo.bl_true = Ae(:,2:4) - Ae(:,1);
geo.R_true  = R_true;
geo.phi = zeros(3,4);
for k = 1:4
    geo.phi(:,k) = sqrt(sum((S - Ae(:,k)').^2, 2)) / cfg.lambda;
end
geo.y_true = -(geo.phi(:,2:4) - geo.phi(:,1));
% integer truth is defined per epoch (it depends on the measured fraction): round(y_true - frac(y))

bound = cfg.L/cfg.lambda;
nmin  = floor(-bound) - 1;
nmax  = ceil(bound) + 1;
[g1,g2,g3] = ndgrid(nmin:nmax, nmin:nmax, nmin:nmax);
geo.Ngrid = [g1(:)'; g2(:)'; g3(:)'];
geo.bound = bound;

Ui   = inv(geo.U);
P    = Ui*Ui';
SigN = kron(cfg.Pm, P);                        % baseline covariance, unit scale (multiply by sm^2)
Wm   = inv(cfg.Pm);
[Vw, Dw] = eig(Wm);
Wh   = Vw*diag(sqrt(diag(Dw)))*Vw';           % W^(1/2)
Gm   = geo.U/cfg.lambda;                       % y = Gm * (L R)
Ginv = inv(Gm);

R = struct();
rng(cfg.seed);

fprintf('==== A/B/C: paper method, ablation, R-constrained cost ====\n');
for si = 1:numel(cfg.sigma_list_mm)
    sig = cfg.sigma_list_mm(si);
    sm  = sig*1e-3;
    sig_phi = sm/cfg.lambda;
    E   = load(fullfile(dataDir, sprintf('noise_s%d.mat', sig))); E = E.E;
    Sg6 = cell(1,1); %#ok<NASGU>
    cntA = struct('ok_full',0,'ok_pruned',0,'same',0,'n_full',0,'n_pruned',0, ...
                  'ok_L1',0,'ok_L2',0,'n_det',0,'n_pass',0,'n_unique',0, ...
                  'ok_cost_full',0,'n_cost_full',0,'same_cost_full',0, ...
                  'ok_cost_pruned',0,'same_cost_pruned',0, ...
                  't_full',0,'t_pruned',0);
    N = cfg.N_mc;
    % pairwise covariances for the pruning test (unit scale times sm^2)
    S6 = cell(3,3);
    for a = 1:3
        for b = a+1:3
            idx = [3*a-2:3*a, 3*b-2:3*b];
            S6{a,b} = sm^2*SigN(idx, idx);
        end
    end
    doCostFull = any(cfg.cost_full_sigmas == sig);
    for mc = 1:N
        ph = geo.phi + sig_phi*E(:,:,mc);
        y  = -(ph(:,2:4) - ph(:,1));
        [candN, candB, candC] = make_candidates(y, sm, geo, cfg);
        if any(cellfun(@(x) size(x,2), candB) == 0)
            continue
        end
        truthN = round(geo.y_true - (y - floor(y)));   % per-epoch truth in the N + frac(y) convention
        n1 = size(candB{1},2); n2 = size(candB{2},2); n3 = size(candB{3},2);

        % ---- A1: full joint min-T (paper method)
        tic;
        [bestIdx, Tall, rL1, rL2, ndetAll, nAdm] = joint_full(candB, sm, SigN, cfg);
        cntA.t_full = cntA.t_full + toc;
        [i1,i2,i3] = ind2sub([n1 n2 n3], bestIdx);
        estFull = [candN{1}(:,i1), candN{2}(:,i2), candN{3}(:,i3)];
        okFull  = isequal(estFull, truthN);
        cntA.ok_full = cntA.ok_full + okFull;
        cntA.n_full  = cntA.n_full + numel(Tall);

        % ---- A2: pairwise orthogonality pruning, then the same joint min-T
        tic;
        keep = pair_prune(candB, S6, cfg);
        [bestP, ~] = joint_subset(candB, keep, sm, SigN, cfg);
        cntA.t_pruned = cntA.t_pruned + toc;
        cntA.n_pruned = cntA.n_pruned + numel(keep);
        [j1,j2,j3] = ind2sub([n1 n2 n3], bestP);
        estP = [candN{1}(:,j1), candN{2}(:,j2), candN{3}(:,j3)];
        okP  = isequal(estP, truthN);
        cntA.ok_pruned = cntA.ok_pruned + okP;
        cntA.same = cntA.same + isequal([i1 i2 i3], [j1 j2 j3]);

        % ---- B: length-only ablation (sum |residual| and sum of squared residuals)
        [~, iL1] = min(rL1(:));  [a1,a2,a3] = ind2sub([n1 n2 n3], iL1);
        [~, iL2] = min(rL2(:));  [b1,b2,b3] = ind2sub([n1 n2 n3], iL2);
        cntA.ok_L1 = cntA.ok_L1 + isequal([candN{1}(:,a1), candN{2}(:,a2), candN{3}(:,a3)], truthN);
        cntA.ok_L2 = cntA.ok_L2 + isequal([candN{1}(:,b1), candN{2}(:,b2), candN{3}(:,b3)], truthN);
        cntA.n_det  = cntA.n_det + ndetAll;
        cntA.n_pass = cntA.n_pass + nAdm;
        cntA.n_unique = cntA.n_unique + (nAdm == 1);

        % ---- C: R-constrained cost rule (pruned set always; full set for selected levels)
        Cb_list = triple_list(candC, keep, [n1 n2 n3]);
        costs = zeros(size(keep));
        for q = 1:numel(keep)
            costs(q) = cost_rule_min(Cb_list(:,:,q), Gm, cfg.L, Wh);
        end
        [~, qb] = min(costs);
        kb = keep(qb);
        [c1,c2,c3] = ind2sub([n1 n2 n3], kb);
        estC = [candN{1}(:,c1), candN{2}(:,c2), candN{3}(:,c3)];
        cntA.ok_cost_pruned = cntA.ok_cost_pruned + isequal(estC, truthN);
        cntA.same_cost_pruned = cntA.same_cost_pruned + isequal(estC, estP);

        if doCostFull && mc <= cfg.N_cost_full
            cntA.n_cost_full = cntA.n_cost_full + 1;
            Cfull = triple_list(candC, 1:(n1*n2*n3), [n1 n2 n3]);
            costsF = zeros(1, n1*n2*n3);
            ok_idx = find(~isinf(Tall));              % same admissible set as the min-T rule
            for q = ok_idx(:)'
                costsF(q) = cost_rule_min(Cfull(:,:,q), Gm, cfg.L, Wh);
            end
            costsF(isinf(Tall(:))') = Inf;
            [~, qf] = min(costsF);
            [f1,f2,f3] = ind2sub([n1 n2 n3], qf);
            estF = [candN{1}(:,f1), candN{2}(:,f2), candN{3}(:,f3)];
            cntA.ok_cost_full = cntA.ok_cost_full + isequal(estF, truthN);
            cntA.same_cost_full = cntA.same_cost_full + isequal(estF, estFull);
        end
    end

    Rk = struct();
    Rk.sigma_mm        = sig;
    Rk.N               = N;
    Rk.correct_full    = cntA.ok_full/N;
    Rk.correct_pruned  = cntA.ok_pruned/N;
    Rk.same_full_pruned= cntA.same/N;
    Rk.triples_full    = cntA.n_full/N;
    Rk.triples_pruned  = cntA.n_pruned/N;
    Rk.time_full_ms    = 1e3*cntA.t_full/N;
    Rk.time_pruned_ms  = 1e3*cntA.t_pruned/N;
    Rk.correct_L1      = cntA.ok_L1/N;
    Rk.correct_L2      = cntA.ok_L2/N;
    Rk.det_pos_mean    = (cntA.n_full - cntA.n_det)/N;
    Rk.pass_chi2_mean  = cntA.n_pass/N;
    Rk.unique_pass     = cntA.n_unique/N;
    Rk.correct_cost_pruned = cntA.ok_cost_pruned/N;
    Rk.same_cost_pruned    = cntA.same_cost_pruned/N;
    % Same field set at every noise level (MATLAB cannot assign structs with different fields into one array)
    Rk.N_cost_full       = cntA.n_cost_full;
    Rk.correct_cost_full = NaN;
    Rk.same_cost_full    = NaN;
    if cntA.n_cost_full > 0
        Rk.correct_cost_full = cntA.ok_cost_full/cntA.n_cost_full;
        Rk.same_cost_full    = cntA.same_cost_full/cntA.n_cost_full;
    end
    R.level(si) = Rk;

    fprintf('\n-- sigma = %d mm, N = %d --\n', sig, N);
    fprintf('A  correct: full min-T %.4f | pruned min-T %.4f | same selection %.4f\n', Rk.correct_full, Rk.correct_pruned, Rk.same_full_pruned);
    fprintf('A  triples per epoch: full %.1f | pruned %.2f\n', Rk.triples_full, Rk.triples_pruned);
    fprintf('A  time per epoch (candidates + decision): full %.1f ms | pruned %.2f ms\n', Rk.time_full_ms, Rk.time_pruned_ms);
    fprintf('B  correct, length-only: L1 %.4f | L2 %.4f\n', Rk.correct_L1, Rk.correct_L2);
    fprintf('B  det>0 triples %.1f | chi2-passing triples %.2f | unique %.3f\n', Rk.det_pos_mean, Rk.pass_chi2_mean, Rk.unique_pass);
    fprintf('C  R-cost (pruned set): correct %.4f | same as min-T %.4f\n', Rk.correct_cost_pruned, Rk.same_cost_pruned);
    if Rk.N_cost_full > 0
        fprintf('C  R-cost (full set, %d epochs): correct %.4f | same as min-T %.4f\n', Rk.N_cost_full, Rk.correct_cost_full, Rk.same_cost_full);
    end
end

%% ---------------- D: Monte Carlo ambiguity-PDF + LAMBDA-type comparator ----------------
fprintf('\n==== D: Monte Carlo ambiguity PDF + ILS comparator ====\n');
for pi_ = 1:numel(cfg.prior_deg)
    pd = cfg.prior_deg(pi_);
    for si = 1:numel(cfg.sigma_list_mm)
        sig = cfg.sigma_list_mm(si);
        sm  = sig*1e-3;
        sig_phi = sm/cfg.lambda;
        E   = load(fullfile(dataDir, sprintf('noise_s%d.mat', sig))); E = E.E;
        Q   = sig_phi^2*kron(eye(3), cfg.Pm);       % row-major 9-vector covariance (cycles)
            Lq  = chol(Q, 'lower');
        okc = 0; tt = 0;
        for mc = 1:cfg.N_sun
            ph = geo.phi + sig_phi*E(:,:,mc);
            y  = -(ph(:,2:4) - ph(:,1));
            Phi_frac = y - floor(y);
            tic;
            if isnan(pd)
                Rs = random_rotations(cfg.Ns);
            else
                Rs = prior_rotations(cfg.Ns, geo.R_true, pd);
            end
            est = sun_epoch(Phi_frac, Rs, Lq, Gm, Ginv, cfg);
            tt = tt + toc;
            okc = okc + isequal(est, round(geo.y_true - Phi_frac));
        end
        Rd = struct('prior_deg', pd, 'sigma_mm', sig, 'Ns', cfg.Ns, 'Nc', cfg.Nc, ...
                    'N', cfg.N_sun, 'correct', okc/cfg.N_sun, 'time_ms_per_epoch', 1e3*tt/cfg.N_sun);
        R.sun(pi_, si) = Rd;
        if isnan(pd)
            lab = 'no prior';
        else
            lab = sprintf('prior +-%g deg', pd);
        end
        fprintf('%-12s sigma %d mm: correct %.4f | time %.1f ms/epoch\n', lab, sig, Rd.correct, Rd.time_ms_per_epoch);
    end
end

if ~isfolder(outDir), mkdir(outDir); end
save(fullfile(outDir,'gnss_comparisons_results.mat'), 'R', 'cfg');
fprintf('\nSaved gnss_comparisons_results.mat\n');

%% ======================================================================
%% Local functions
%% ======================================================================

function [candN, candB, candC] = make_candidates(y, sm, geo, cfg)
% Per-baseline candidates: integer grid + measured fraction, length pre-filter.
candN = cell(1,3); candB = cell(1,3); candC = cell(1,3);
for k = 1:3
    frac = y(:,k) - floor(y(:,k));
    C    = geo.Ngrid + frac;
    feas = all(abs(C) <= geo.bound + cfg.k_bound*sqrt(2)*sm/cfg.lambda, 1);   % |y| <= L/lambda plus noise margin
    C    = C(:,feas);
    Nk   = geo.Ngrid(:,feas);
    Bc   = geo.U \ (C*cfg.lambda);
    nb   = sqrt(sum(Bc.^2, 1));
    Bh   = Bc ./ nb;
    sn   = sqrt(2)*sm*sqrt(sum((geo.U' \ Bh).^2, 1));
    keep = abs(nb - cfg.L) < max(cfg.k_pre*sn, 1e-6);
    candN{k} = Nk(:,keep);
    candB{k} = Bc(:,keep);
    candC{k} = C(:,keep);
end
end

function [bestIdx, Tall, rL1, rL2, ndet, nAdm] = joint_full(candB, sm, SigN, cfg)
% Joint min-T over all triples (paper method). Also returns length residuals for the ablation.
n1 = size(candB{1},2); n2 = size(candB{2},2); n3 = size(candB{3},2);
Tall = Inf(n1,n2,n3);
rL1  = zeros(n1,n2,n3);
rL2  = zeros(n1,n2,n3);
nb1 = sqrt(sum(candB{1}.^2,1)); nb2 = sqrt(sum(candB{2}.^2,1)); nb3 = sqrt(sum(candB{3}.^2,1));
ndet = 0; nAdm = 0;
for i1 = 1:n1
    for i2 = 1:n2
        for i3 = 1:n3
            rr = [abs(nb1(i1)-cfg.L), abs(nb2(i2)-cfg.L), abs(nb3(i3)-cfg.L)];
            rL1(i1,i2,i3) = sum(rr);
            rL2(i1,i2,i3) = sum(rr.^2);
            B = [candB{1}(:,i1), candB{2}(:,i2), candB{3}(:,i3)];
            if det(B) < 0
                ndet = ndet + 1;
                continue
            end
            [g, J] = orth_stat(B, cfg.L, cfg.pairs);
            Sn = J*SigN*J';
            if rcond(Sn) < 1e-10
                continue
            end
            T = (g' * (Sn \ g)) / sm^2;
            Tall(i1,i2,i3) = T;
            if T < cfg.thr
                nAdm = nAdm + 1;
            end
        end
    end
end
[~, bestIdx] = min(Tall(:));
end

function keep = pair_prune(candB, S6, cfg)
% Linear index list of triples whose three pairwise orthogonality residuals all pass the pair test.
n1 = size(candB{1},2); n2 = size(candB{2},2); n3 = size(candB{3},2);
m01 = pair_mask(candB{1}, candB{2}, S6{1,2}, cfg);
m02 = pair_mask(candB{1}, candB{3}, S6{1,3}, cfg);
m12 = pair_mask(candB{2}, candB{3}, S6{2,3}, cfg);
keep = [];
for i1 = 1:n1
    for i2 = 1:n2
        if ~m01(i1,i2), continue; end
        for i3 = 1:n3
            if m02(i1,i3) && m12(i2,i3)
                keep(end+1) = sub2ind([n1 n2 n3], i1, i2, i3); %#ok<AGROW>
            end
        end
    end
end
end

function m = pair_mask(Ba, Bb, S6, cfg)
% Pair test: (b_a . b_b / L^2)^2 / Var < thr_pair, Var from the 6x6 covariance of [b_a; b_b].
na = size(Ba,2); nb = size(Bb,2);
m = false(na, nb);
for a = 1:na
    for b = 1:nb
        dt   = Ba(:,a)'*Bb(:,b)/cfg.L^2;
        grad = [Bb(:,b); Ba(:,a)]/cfg.L^2;
        v    = grad'*S6*grad;
        m(a,b) = (dt^2/max(v, 1e-300)) < cfg.thr_pair;
    end
end
end

function [bestIdx, bestT] = joint_subset(candB, keep, sm, SigN, cfg)
% Min-T over a list of linear triple indices.
n1 = size(candB{1},2); n2 = size(candB{2},2); n3 = size(candB{3},2);
bestT = Inf; bestIdx = NaN;
for q = 1:numel(keep)
    [i1,i2,i3] = ind2sub([n1 n2 n3], keep(q));
    B = [candB{1}(:,i1), candB{2}(:,i2), candB{3}(:,i3)];
    if det(B) < 0, continue; end
    [g, J] = orth_stat(B, cfg.L, cfg.pairs);
    Sn = J*SigN*J';
    if rcond(Sn) < 1e-10, continue; end
    T = (g' * (Sn \ g)) / sm^2;
    if T < bestT
        bestT = T; bestIdx = keep(q);
    end
end
end

function Cb = triple_list(candC, keep, sz)
% Stack of 3x3 candidate cycle matrices (columns = baselines) for a list of linear triple indices.
Cb = zeros(3,3,numel(keep));
for q = 1:numel(keep)
    [i1,i2,i3] = ind2sub(sz, keep(q));
    Cb(:,:,q) = [candC{1}(:,i1), candC{2}(:,i2), candC{3}(:,i3)];
end
end

function cost = cost_rule_min(Cb, Gm, L, Wh)
% min over R in SO(3) of || (Cb - L*Gm*R) * Wh ||_F^2, Gauss-Newton from an SVD start.
X = Gm'*Cb;
[Uu, ~, Vv] = svd(X);                          % MATLAB/Octave return V, not V'
if det(Uu*Vv') < 0
    Uu(:,3) = -Uu(:,3);
end
Rr = Uu*Vv';
h = 1e-6; I3 = eye(3);
for it = 1:8
    r = resid(Rr, Cb, Gm, L, Wh);
    Jm = zeros(9,3);
    for i = 1:3
        Ri  = rotvec2mat(h*I3(:,i));
        Jm(:,i) = (resid(Rr*Ri, Cb, Gm, L, Wh) - resid(Rr*Ri', Cb, Gm, L, Wh))/(2*h);
    end
    JTJ = Jm'*Jm + 1e-9*eye(3);
    delta = -(JTJ \ (Jm'*r));
    Rr = Rr*rotvec2mat(delta);
end
r = resid(Rr, Cb, Gm, L, Wh);
cost = sum(r.^2);
end

function r = resid(Rm, Cb, Gm, L, Wh)
M = (Cb - L*Gm*Rm)*Wh;
r = M(:);
end

function Rm = rotvec2mat(w)
th = sqrt(sum(w.^2));
if th < 1e-12
    Rm = eye(3); return
end
k = w/th;
K = [0 -k(3) k(2); k(3) 0 -k(1); -k(2) k(1) 0];
Rm = eye(3) + sin(th)*K + (1 - cos(th))*(K*K);
end

function [g, J] = orth_stat(B, L, pairs)
% g = vech(B'B/L^2 - I) and Jacobian with respect to vec([b1; b2; b3]).
g = zeros(6,1);
J = zeros(6,9);
for r = 1:6
    i = pairs(r,1); j = pairs(r,2);
    g(r) = B(:,i)'*B(:,j)/L^2 - (i == j);
    if i == j
        J(r, 3*i-2:3*i) = 2*B(:,i)'/L^2;
    else
        J(r, 3*i-2:3*i) = B(:,j)'/L^2;
        J(r, 3*j-2:3*j) = B(:,i)'/L^2;
    end
end
end

function Rs = random_rotations(Ns)
% Haar-uniform rotations from uniform unit quaternions.
q = randn(4, Ns);
q = q ./ sqrt(sum(q.^2, 1));
Rs = zeros(3,3,Ns);
for n = 1:Ns
    Rs(:,:,n) = quat2mat(q(:,n));
end
end

function Rs = prior_rotations(Ns, R0, deg)
% Rotations within +-deg of R0 (uniform angle, random axis).
Rs = zeros(3,3,Ns);
ax = randn(3, Ns);
ax = ax ./ sqrt(sum(ax.^2, 1));
an = (2*rand(1,Ns) - 1)*deg*pi/180;
for n = 1:Ns
    Rs(:,:,n) = R0*rotvec2mat(ax(:,n)*an(n));
end
end

function Rm = quat2mat(q)
w = q(1); x = q(2); y = q(3); z = q(4);
Rm = [1-2*(y^2+z^2), 2*(x*y-z*w),   2*(x*z+y*w);
      2*(x*y+z*w),   1-2*(x^2+z^2), 2*(y*z-x*w);
      2*(x*z-y*w),   2*(y*z+x*w),   1-2*(x^2+y^2)];
end

function est = sun_epoch(Phi_frac, Rs, Lq, Gm, Ginv, cfg)
% Monte Carlo ambiguity PDF (particles R_i and noise V_i) -> float mean/cov -> N_c nearest integers
% -> candidate scored by min_R || (Phi_frac + N_c) - Gm*L*R ||_F.
Ns = size(Rs,3);
Nv = zeros(9, Ns);
for n = 1:Ns
    Nv(:,n) = vec9(Gm*(cfg.L*Rs(:,:,n)) - Phi_frac);
end
V  = Lq*randn(9, Ns);
Nv = Nv + V;
mu = mean(Nv, 2);
Dv = Nv - mu;
Cv = (Dv*Dv')/(Ns - 1);
cands = knearest(mu, Cv, cfg.Nc);
est = zeros(3,3);
bestRes = Inf;
for q = 1:numel(cands)
    Mc = Phi_frac + unvec9(cands{q});
    Rc = proj_so3(Ginv*Mc/cfg.L);
    res = sum(sum((Mc - Gm*(cfg.L*Rc)).^2));
    if res < bestRes
        bestRes = res; est = unvec9(cands{q});
    end
end
end

function v = vec9(M)
v = reshape(M.', 9, 1);
end

function M = unvec9(v)
M = reshape(v, 3, 3).';
end

function Rm = proj_so3(X)
[Uu, ~, Vv] = svd(X);                          % MATLAB/Octave return V, not V'
Rm = Uu*Vv';
if det(Rm) < 0
    Uu(:,3) = -Uu(:,3);
    Rm = Uu*Vv';
end
end

function cands = knearest(a, Q, Nc)
% Exact N_c nearest integer vectors to a in the metric Q^-1 (Fincke-Pohst on L D L').
n = numel(a);
Lm = eye(n); d = zeros(n,1); A = Q;
for i = 1:n
    d(i) = A(i,i);
    Lm(i+1:n, i) = A(i+1:n, i)/d(i);
    A(i+1:n, i+1:n) = A(i+1:n, i+1:n) - d(i)*(Lm(i+1:n,i)*Lm(i+1:n,i)');
end
R2 = 1;
while true
    [Z, Dist] = enum_tree(1, n, a, Lm, d, R2, zeros(n,1), zeros(n,1), 0);
    if size(Z,2) >= Nc
        break
    end
    R2 = 2*R2;
end
[~, ord] = sort(Dist);
ord = ord(1:Nc);
cands = cell(1, Nc);
for q = 1:Nc
    cands{q} = Z(:, ord(q));
end
end

function [Z, Dist] = enum_tree(i, n, a, Lm, d, R2, z, e, partial)
% Recursive enumeration over levels i..n; returns all leaves with total distance <= R2.
Z = zeros(n, 0); Dist = zeros(1, 0);
if i > n
    Z = z; Dist = partial;
    return
end
s = 0;
for j = 1:i-1
    s = s + Lm(i,j)*e(j);
end
B = R2 - partial;
if B < 0
    return
end
half = sqrt(B*d(i));
center = a(i) - s;
for zi = ceil(center - half):floor(center + half)
    ei = center - zi;
    z2 = z; z2(i) = zi;
    e2 = e; e2(i) = ei;
    [Zs, Ds] = enum_tree(i+1, n, a, Lm, d, R2, z2, e2, partial + ei*ei/d(i));
    if ~isempty(Ds)
        Z = [Z, Zs]; Dist = [Dist, Ds]; %#ok<AGROW>
    end
end
end
