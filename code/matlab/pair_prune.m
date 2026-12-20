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
