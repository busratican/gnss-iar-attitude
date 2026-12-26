function out = solve_epoch(y, geo, cfg, sm, SigN, S6, truthN)
%SOLVE_EPOCH  Full solution for one epoch: candidate generation, pair pruning, min-T selection.
%   Pair pruning is LOSSLESS by Proposition 1, so the result equals that of
%   the exhaustive search; only the speed differs. The N=2000 and 60-geometry
%   sweeps were impractical with the exhaustive search (~2e4 triples per epoch, reduced to ~1-10).
out = struct('ok',false,'correct',false,'nPass',0,'T_truth',NaN, ...
             'T_best',NaN,'T_second',NaN,'err_mm',NaN,'ang_deg',NaN,'estN',[]);

[candN, candB] = make_cands(y, sm, geo, cfg);
if any(cellfun(@(x) size(x,2), candB) == 0), return; end
n = cellfun(@(x) size(x,2), candB);

keep = pair_prune(candB, S6, cfg);
if isempty(keep), return; end

bestT = inf; secondT = inf; bi = NaN; nPass = 0;
for q = 1:numel(keep)
    [i1,i2,i3] = ind2sub(n, keep(q));
    B = [candB{1}(:,i1), candB{2}(:,i2), candB{3}(:,i3)];
    if det(B) < 0, continue; end                 % yansima
    [g, J] = orth_stat(B, cfg.L, cfg.pairs);
    Sn = J*SigN*J';
    if rcond(Sn) < 1e-10, continue; end
    T = (g' * (Sn \ g)) / sm^2;
    if T < cfg.thr, nPass = nPass + 1; end
    if T < bestT
        secondT = bestT; bestT = T; bi = keep(q);
    elseif T < secondT
        secondT = T;
    end
end
if isnan(bi), return; end

[i1,i2,i3] = ind2sub(n, bi);
estN = [candN{1}(:,i1), candN{2}(:,i2), candN{3}(:,i3)];
estB = [candB{1}(:,i1), candB{2}(:,i2), candB{3}(:,i3)];

out.ok       = true;
out.estN     = estN;
out.nPass    = nPass;
out.T_best   = bestT;
out.T_second = secondT;
out.correct  = isequal(estN, truthN);
out.err_mm   = sqrt(mean(sum((estB - geo.bl_true).^2, 1)))*1000;

% Attitude error: the selected baseline matrix is projected onto SO(3)
Rtrue = geo.bl_true / cfg.L;
[Uu,~,Vv] = svd(estB / cfg.L);
Rh = Uu*Vv';
if det(Rh) < 0, Uu(:,3) = -Uu(:,3); Rh = Uu*Vv'; end
% Attitude angle: acos((tr-1)/2) is ill-conditioned for small angles (returns
% exactly zero for 1e-7 deg). The identity ||R - Rh||_F = 2*sqrt(2)*sin(theta/2)
% is used instead, which is stable; for large angles the two agree.
out.ang_deg = 2*asind(min(1, norm(Rtrue - Rh, 'fro')/(2*sqrt(2))));

% T of the true triple (for the chi-square tail)
idx = zeros(1,3); inAll = true;
for k = 1:3
    m = find(all(candN{k} == truthN(:,k), 1), 1);
    if isempty(m), inAll = false; break; end
    idx(k) = m;
end
if inAll
    Bt = [candB{1}(:,idx(1)), candB{2}(:,idx(2)), candB{3}(:,idx(3))];
    [gt, Jt] = orth_stat(Bt, cfg.L, cfg.pairs);
    Snt = Jt*SigN*Jt';
    if rcond(Snt) >= 1e-10
        out.T_truth = (gt' * (Snt \ gt)) / sm^2;
    end
end
end
