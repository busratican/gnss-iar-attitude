function [g, J] = orth_stat(B, L, pairs)
%ORTH_STAT  Orthonormality residual and its Jacobian.
%   g = vech(B'B/L^2 - I), 6 conditions: 3 lengths (diagonal), 3 orthogonality (off-diagonal).
%   J = dg/dvec([b1; b2; b3]), 6x9.
%
%   Shared by gnss_sd_joint_ia.m and gen_sweep.m. Each previously had its own
%   copy; keeping one implementation removes the risk of divergence.
%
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
