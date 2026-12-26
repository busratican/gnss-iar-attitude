%% Scenario generation from the real GPS almanac (produces Table I and sat.mat)
%
% This script replaces the earlier gen_scenario.mlx. The one essential
% difference is
%
%   gen_scenario.mlx:  [satPos,satVel] = gnssconstellation(stopTime);
%   this script:       [satPos,satVel,satID] = gnssconstellation(stopTime, alm);
%
% Without navigation data, gnssconstellation models an idealized GPS
% constellation in which every satellite has the same nominal orbit radius
% and no PRN is returned. With the almanac, real satellite positions and PRN
% numbers are obtained.
%
% ALMANAC: the script downloads the file itself (websave below). To download
% manually, use the following address (note the capitalized "Yuma" folder):
%   https://www.navcen.uscg.gov/sites/default/files/gps/almanac/2024/Yuma/322.alm
% NAVCEN pattern: almanac/YYYY/Yuma/NNN.alm (NNN = day of year;
% 17 November 2024 -> 322).
% Alternative mirror (browser only):
%   https://celestrak.org/GPS/almanac/Yuma/2024/almanac.yuma.week0293.061440.txt
%
% ACCURACY NOTE: the almanac is coarser than the broadcast ephemeris
% (kilometer-level orbit error). At 20 000 km range this affects the LOS unit
% vectors at the 1e-4 level, i.e. the fourth decimal of Table I. This is
% sufficient for the geometry example; for higher accuracy, supply the RINEX
% broadcast ephemeris of the same epoch (brdc3220.24n) to gnssconstellation
% with GNSSFileType="RINEX".
%
% Required toolboxes: Navigation, Aerospace, Satellite Communications.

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


%% ---- Time ----
tle     = fullfile(dataDir, "zarya.tle");
tleData = tleread(tle);
epoch   = tleData.Epoch;              % 2024-11-17 02:15:22.521 UTC

% The scenario is 5 hours after the TLE epoch. Table I of the paper refers to
% this instant; SGP4 agrees to 28.9 m. At the epoch itself the difference is 6165 km.
startTime  = epoch;
stopTime   = startTime + hours(5);    % 2024-11-17 07:15:22.521 UTC
sampleTime = 60;

%% ---- ISS position (Table I) ----
sc  = satelliteScenario(startTime, stopTime, sampleTime);
iss = satellite(sc, tle);
[ecefpos, ecefvel] = states(iss, stopTime, 'coordinateFrame', 'ecef');
ecefpos = ecefpos(:);

fprintf('ISS ECEF @ %s\n', string(stopTime, 'yyyy-MM-dd HH:mm:ss.SSS'));
fprintf('  X = %+.4e  Y = %+.4e  Z = %+.4e m\n', ecefpos);
fprintf('  Table I    : +2.7698e+06  -6.1860e+06  -4.4840e+05 m\n');

%% ---- GPS satellites: real almanac ----
almFile = fullfile(dataDir, "322.alm");
if ~isfile(almFile)
    doy = day(stopTime, 'dayofyear');
    url = sprintf(['https://www.navcen.uscg.gov/sites/default/files/gps/' ...
                   'almanac/%d/Yuma/%03d.alm'], year(stopTime), doy);
    fprintf('Downloading almanac: %s\n', url);
    websave(almFile, url);
end
alm = yumaread(almFile);

% GNSSFileType is REQUIRED. Without it gnssconstellation tries to parse the
% navigation data with the default type and fails inside GNSSConstellationObject.
% Valid values: "RINEX", "SEM", "YUMA", "galalmanac".
[satPos, satVel, satID] = gnssconstellation(stopTime, alm, 'GNSSFileType', 'YUMA');

% Radius spread: a real almanac should give tens to hundreds of km.
r = vecnorm(satPos, 2, 2);
fprintf('\nSatellite radii: min %.1f km, max %.1f km, spread %.1f km\n', ...
        min(r)/1e3, max(r)/1e3, (max(r)-min(r))/1e3);
if (max(r)-min(r)) < 1e3
    warning(['Spread below 1 km. gnssconstellation is probably using the ' ...
             'idealized model; the almanac may not have been read.']);
end

%% ---- Visibility and selection constraint ----
% These are two different things:
%   maskAngle     : PHYSICAL visibility. At 420 km the Earth limb is at about
%                   -20.3 deg in the local frame, so 0 deg is a valid
%                   assumption, but an assumption and stated in the paper.
%   selMinElevDeg : SELECTION constraint, a design decision. At low elevation
%                   multipath from the ISS structure (radiators, arrays, truss,
%                   docked vehicles) is largest, typically 5-10 mm on carrier
%                   phase and up to lambda/4 = 48 mm, and is not common to the
%                   two antennas of a 1 m baseline.
maskAngle     = 0;
selMinElevDeg = 10;        % <-- design decision: 10 minimum, 15 safer.

% SECOND CASE (sensitivity): force specific PRNs instead of applying the rule.
% Leave empty to apply the rule and produce the primary case.
%   Primary case : forcePRN = [];          outName = 'sat.mat';
%   Median case  : forcePRN = [5 17 22];   outName = 'sat_median.mat';
% The two are written to separate files so that neither overwrites the other.
forcePRN = [];
outName  = 'sat.mat';

lla = ecef2lla(ecefpos');
[az, el, vis] = lookangles(lla, satPos, maskAngle);
fprintf('%d satellites visible (mask %g deg).\n', nnz(vis), maskAngle);

%% ---- Satellite selection ----
% RULE: among the triples whose minimum elevation exceeds selMinElevDeg, take
% the one with the smallest baseline DOP, sqrt(tr((U'U)^-1)). Ties are broken
% by the smaller PRN sum. The rule is deterministic and, being an argmin, is
% stable against small almanac perturbations; a median rule would NOT be,
% because DOP values near the median are dense (~0.01 apart) and the order jumps.
%
% WHY NOT HIGHEST ELEVATION: if all three satellites are high, the LOS vectors
% cluster around the zenith and U becomes near-singular. On this almanac that
% rule selected PRN 13/19/15: sqrt(tr(P)) = 52.1, i.e. 73.7 mm baseline error
visIdx = find(vis);
if numel(visIdx) < 3, error('Fewer than 3 visible satellites: %d', numel(visIdx)); end
combos = nchoosek(visIdx(:)', 3);
nC     = size(combos,1);
dopAll = inf(nC,1);
minElv = zeros(nC,1);
for q = 1:nC
    idx = combos(q,:);
    Dq  = satPos(idx,:) - ecefpos';
    Uq  = Dq ./ vecnorm(Dq, 2, 2);
    sv  = svd(Uq);
    if min(sv) < 1e-3, continue; end             % nearly coplanar
    dopAll(q) = sqrt(sum(1 ./ sv.^2));           % = sqrt(tr((U'U)^-1))
    minElv(q) = min(el(idx));
end
okAll = isfinite(dopAll);
okSel = okAll & (minElv >= selMinElevDeg);
assert(any(okAll), 'No well-conditioned triple.');
assert(any(okSel), 'No triple satisfies the elevation constraint (selMinElevDeg = %g).', selMinElevDeg);

fprintf(['\nDOP_b distribution (%d visible satellites, %d valid triples): ' ...
         'min %.3f, median %.3f, max %.1f\n'], ...
        numel(visIdx), nnz(okAll), min(dopAll(okAll)), median(dopAll(okAll)), max(dopAll(okAll)));
fprintf('  Elevation constraint >= %g deg: %d triples remain, best %.3f\n', ...
        selMinElevDeg, nnz(okSel), min(dopAll(okSel)));

% SELECTION: deterministic choice by PRN sum within a 1% DOP band.
% A plain argmin is FRAGILE: on this almanac, under the 10 deg mask, the two
% best DOP values are 1.7699 and 1.7719, i.e. 0.11% apart. The km-level orbit
% error of the almanac moves the LOS vectors by 1e-4 and can swap the ORDER
% at such close values, making the selected PRNs a discontinuous function of
% the input. Triples within the band are geometrically equivalent (DOP within
% 1%), so choosing among them by a fixed rule is both deterministic and
% robust to perturbation.
dopTol  = 0.01;
bestIn  = min(dopAll(okSel));
band    = okSel & (dopAll <= bestIn*(1 + dopTol));
cand    = find(band);
prnSum  = arrayfun(@(q) sum(idnum(satID(combos(q,:)))), cand);
[~, oP] = sortrows([prnSum, dopAll(cand)]);
qb      = cand(oP(1));
sel     = combos(qb,:);
fprintf('  1%% band: %d triples (DOP <= %.4f), selected by PRN sum\n', ...
        numel(cand), bestIn*(1 + dopTol));

% Diagnostics: best DOP values in the band and the margin of the plain argmin.
[~, o]    = sort(dopAll(cand));
top       = dopAll(cand(o(1:min(5,numel(o)))));
if numel(top) >= 2
    dopMargin = (top(2) - top(1)) / top(1);
else
    dopMargin = Inf;        % single candidate: no competition, fragility question moot
end
fprintf('  Best %d DOP values in band: %s\n', numel(top), strjoin(compose('%.4f', top(:)'), ', '));
fprintf('  Plain argmin margin (dop2-dop1)/dop1 = %.3f%%', 100*dopMargin);
if dopMargin < dopTol
    fprintf('  (argmin would be fragile; the band rule covers this)\n');
else
    fprintf('\n');
end

% Sensitivity case: the median geometry, reported as a second case.
% NOTE: 'cand' is now the 1% BAND; the median search cannot be done inside it.
% The search is over all triples that satisfy the same elevation constraint
% as the primary selection (okSel), so that the two cases are comparable.
selIdx   = find(okSel);
medSel   = median(dopAll(okSel));
[~, im]  = min(abs(dopAll(selIdx) - medSel));
selMed   = combos(selIdx(im),:);
prnMed   = satID(selMed);
dopMed   = dopAll(selIdx(im));
fprintf(['  Sensitivity case (closest to median among >= %g deg triples, ' ...
         'medyan %.4f): PRN %s, DOP_b = %.4f\n'], ...
        selMinElevDeg, medSel, strjoin(string(prnMed(:))', '/'), dopMed);

% If PRNs are forced, override the rule (the DOP distribution was still
% reported above, so the place of the second case within it remains visible).
if ~isempty(forcePRN)
    allNum = idnum(satID);
    sel = zeros(1,3);
    for k = 1:3
        hit = find(allNum == forcePRN(k), 1);
        if isempty(hit)
            error('PRN %g bu almanakta yok.', forcePRN(k));
        end
        sel(k) = hit;
    end
    if ~all(ismember(sel, visIdx))
        warning('At least one forced PRN is not in the visible set.');
    end
    Df = satPos(sel,:) - ecefpos';
    Uf = Df ./ vecnorm(Df, 2, 2);
    svf = svd(Uf);
    fprintf(['\n  FORCED SELECTION: PRN %s, DOP_b = %.4f, lowest elevation ' ...
             '%.2f deg\n'], strjoin(string(forcePRN(:))', '/'), ...
            sqrt(sum(1./svf.^2)), min(el(sel)));
end

% Order of S1,S2,S3: increasing PRN (deterministic, almanac-independent)
[~, ordP] = sort(idnum(satID(sel)));
sel = sel(ordP);
s1e = satPos(sel(1),:);
s2e = satPos(sel(2),:);
s3e = satPos(sel(3),:);
prn = satID(sel);

fprintf('\nSelected satellites (increasing PRN):\n');
for k = 1:3
    fprintf('  PRN %-3s %6.2f deg   [%+.6e %+.6e %+.6e]  r = %.3f km\n', ...
            string(prn(k)), el(sel(k)), satPos(sel(k),:), norm(satPos(sel(k),:))/1e3);
end

Dsel = satPos(sel,:) - ecefpos';
Usel = Dsel ./ vecnorm(Dsel, 2, 2);
svSel = svd(Usel);
dopSel = sqrt(sum(1 ./ svSel.^2));
fprintf(['\nGeometry: det U = %+.4f, DOP_b = %.4f, cond(U) = %.2f\n' ...
         '  expected RMS baseline error at 1 mm noise = %.2f mm\n'], ...
        det(Usel), dopSel, svSel(1)/svSel(3), sqrt(2)*dopSel);
fprintf('  U (full precision, as printed in the paper):\n');
for r = 1:3, fprintf('    %+.6f  %+.6f  %+.6f\n', Usel(r,:)); end

%% ---- Attitude ----
% Yaw-pitch-roll (3-2-1) sequence of 5, 7 and 2 deg, body frame with respect to
% ECEF. Do not change: the paper's results are consistent only with R_EB = BE'.
BE = angle2dcm(5*pi/180, 7*pi/180, 2*pi/180, 'ZYX');
assert(abs(det(BE) - 1) < 1e-12, 'BE is not a proper rotation');

%% ---- Save with provenance ----
% This is the only way a reviewer can verify the tables. The old sat.mat went
% stale silently precisely because these fields were missing.
gen_time    = stopTime;
gen_script  = mfilename('fullpath');
gen_alm     = almFile;
frame       = 'ECEF (WGS84), SGP4 via satelliteScenario';
sat_prn     = prn;
if ~isempty(forcePRN)
    sel_rule = sprintf('forced PRNs %s (sensitivity case)', ...
                       strjoin(string(forcePRN(:))', '/'));
else
    sel_rule = sprintf(['among triples with min elevation >= %g deg, those ' ...
                        'within %g%% of the minimum DOP_b; of these, the one ' ...
                        'with the smallest PRN sum'], selMinElevDeg, 100*dopTol);
end
mask_angle  = maskAngle;
sel_min_elev= selMinElevDeg;
dop_b       = dopSel;
dop_top5    = top(:)';
dop_margin  = dopMargin;
dop_median  = median(dopAll(okAll));
dop_tol     = dopTol;
dop_median_sel = medSel;
vis_prn     = satID(visIdx);

% For the m > 3 extension: ECEF positions and unit LOS vectors of ALL visible
% satellites. After the integers are fixed on the three-satellite subset, the
% remaining m-3 satellites are used for validation (see validate_extra.m).
% Older sat.mat files do not have these fields.
vis_pos = satPos(visIdx,:);                       % (m x 3) ECEF [m]
vis_los = (vis_pos - ecefpos(:)');
vis_los = vis_los ./ vecnorm(vis_los, 2, 2);      % (m x 3) unit LOS
% Which rows of the vis list hold the selected triple?
sel_in_vis = arrayfun(@(q) find(visIdx == q, 1), sel(:));
sens_prn    = prnMed;
sens_dop    = dopMed;
matlab_ver  = version;
try, tb_ver = struct2cell(ver); tb_ver = tb_ver(:)'; catch, tb_ver = {}; end

% SHA-256 of the almanac: a file downloaded on another day must not silently
% produce a different table.
alm_sha256 = '';
try
    fid = fopen(almFile, 'r'); bytes = fread(fid, inf, '*uint8'); fclose(fid);
    md  = java.security.MessageDigest.getInstance('SHA-256');
    alm_sha256 = lower(reshape(dec2hex(typecast(md.digest(bytes), 'uint8'))', 1, []));
    fprintf('\nAlmanac SHA-256: %s\n', alm_sha256);
catch
    warning('SHA-256 could not be computed; record the almanac version manually.');
end

save(fullfile(dataDir,outName), 's1e','s2e','s3e','ecefpos','BE', ...
     'gen_time','gen_script','gen_alm','frame','sat_prn','sel_rule', ...
     'mask_angle','sel_min_elev','dop_b','dop_top5','dop_margin','dop_median', ...
     'vis_prn','vis_pos','vis_los','sel_in_vis', ...
     'sens_prn','sens_dop','alm_sha256','matlab_ver','dop_tol','dop_median_sel');
fprintf('%s saved (with provenance).\n', outName);
fprintf('MATLAB: %s\n', matlab_ver);

%% ---- Check ----
% The difference from Table I must not exceed a few hundred meters. If it
% does, the time or the propagation model differs; resolve before continuing.
d = norm(ecefpos - [2.7698e6; -6.1860e6; -0.4484e6]);
fprintf('Difference from Table I: %.1f m\n', d);
if d > 1e3
    warning('Difference from Table I exceeds 1 km. Check the time and the propagation model.');
end

%% ======================================================================
function n = idnum(v)
%IDNUM  converts satID to a number. Depending on the release, gnssconstellation
% returns a numeric PRN or text such as "G19"; both are handled.
n = str2double(regexprep(string(v), '[^0-9]', ''));
n(isnan(n)) = 0;
n = n(:);
end
