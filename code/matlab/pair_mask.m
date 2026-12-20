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
