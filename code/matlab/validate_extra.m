function [Tv, dofv, r] = validate_extra(Bc, Uex, dphi_ex, sm, cfg)
%VALIDATE_EXTRA  Validation statistic for m > 3 satellites.
%
%   After the integers have been fixed on the three-satellite subset, the
%   candidate baseline matrix Bc is tested against the observations of the
%   remaining m-3 satellites. Their integers are UNKNOWN; what is tested is
%   how close the predicted single difference is to an integer plus the
%   observed fractional part.
%
%   Input:
%     Bc      : 3x3 candidate baseline matrix [m], columns b_1..b_3
%     Uex     : (m-3) x 3, unit LOS vectors of the remaining satellites (one per row)
%     dphi_ex : (m-3) x 3, observed single-difference fractions of those satellites [cycles]
%     sm      : phase noise [m] (per antenna)
%     cfg     : .lambda, .U3inv (inverse of U of the three-satellite subset), .Pm
%
%   Output:
%     Tv   : validation statistic
%     dofv : 3*(m-3)
%     r    : (m-3) x 3 residuals [cycles], in [-0.5, 0.5)
%
%   DERIVATION
%   With w_j = U3^-T u_j and W = [w_j^T] (rows), the residual is
%       r(:,k) = W E3(:,k) - E_ek(:,k),
%   hence
%       Cov(r(:,k), r(:,l)) = sigma_phi^2 (1 + delta_kl) (W W^T + I)
%       Sigma_r = sigma_phi^2 * Pm (x) (W W^T + I)
%   and under a correct fix Tv ~ chi2(3(m-3)).
%
%   STATUS IN THIS REPOSITORY
%   This function does NOT produce the validation table of the paper; that
%   table was produced by code/python/mgt3_study.py (independent Python
%   implementation). This is the MATLAB counterpart of the same statistic,
%   kept for those who wish to wire it into the pipeline, and verified against
%   the Python implementation: on identical input Tv = 726.2135252332,
%   relative difference 6.8e-14.
%
%   To wire it in: call after a candidate is accepted in gnss_sd_joint_ia.m and
%   reject the candidate if Tv >= chi2inv(1-alpha, 3*(m-3)). The required
%   fields exist in sat.mat: vis_los, sel_in_vis.
%
%   Under a wrong fix Bc is displaced by a wavelength-scale amount; since
%   u_j^T U3^-1 E is generally not an integer, the residuals spread over
%   [-0.5, 0.5) and Tv grows. Discriminating power in the synthetic test:
%   79% at m=4, 99.8% at m=6, 100% at m>=8 (sigma_m = 2 mm, alpha = 0.001).

mex  = size(Uex, 1);
dofv = 3*mex;
if mex == 0, Tv = 0; r = zeros(0,3); return; end

sig_phi = sm / cfg.lambda;                      % per-antenna phase noise [cycles]
W = Uex * cfg.U3inv;                            % (m-3) x 3
d = (Uex * Bc) / cfg.lambda - dphi_ex;          % predicted minus observed fraction
r = d - round(d);                               % [-0.5, 0.5)

M  = W*W' + eye(mex);
rv = r(:);                                      % column stacking, baseline by baseline
Si = kron(inv(cfg.Pm), inv(M)) / sig_phi^2;
Tv = rv' * Si * rv;
end
