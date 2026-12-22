%% Senaryo üretimi — GERÇEK GPS almanağı ile (Tablo I-IV'ü yeniler)
%
% Bu betik, mevcut gen_scenario.mlx'in yerine geçer. Aradaki tek ama kritik
% fark şu:
%
%   gen_scenario.mlx:  [satPos,satVel] = gnssconstellation(stopTime);
%   bu betik:          [satPos,satVel,satID] = gnssconstellation(stopTime, alm);
%
% MATLAB belgelerine göre gnssconstellation, navigasyon verisi VERİLMEDİĞİNDE
% ideal bir GPS takımyıldızı modeller. İdeal model bütün uyduları aynı nominal
% yarıçapa koyar; makalenin Tablo II'sindeki üç uydunun yarıçaplarının 5 m
% içinde eşit olmasının (26559.710 / 26559.715 / 26559.713 km) sebebi budur.
% Gerçek GPS uyduları belirli bir anda onlarca-yüzlerce km yarıçap saçılması
% gösterir. Ayrıca ideal model PRN numarası döndürmez; uydu kimliği için
% almanak ya da RINEX dosyası gerekir.
%
% ALMANAK: Betik dosyayı kendisi indirir (aşağıdaki websave). Elle indirmek
% isterseniz doğru adres şu -- klasör adı BÜYÜK harfle "Yuma":
%   https://www.navcen.uscg.gov/sites/default/files/gps/almanac/2024/Yuma/322.alm
% NAVCEN'in programatik erişim belgesindeki kalıp: almanac/YYYY/Yuma/NNN.alm
% (NNN = yılın günü; 17 Kasım 2024 -> 322). MathWorks belgesi bu yolu küçük
% harfle yazıyor ve o adres çalışmıyor.
% Alternatif ayna (tarayıcıdan indirilebilir, betikten indirilemez):
%   https://celestrak.org/GPS/almanac/Yuma/2024/almanac.yuma.week0293.061440.txt
%
% HASSASİYET NOTU: Almanak, yayın efemerisinden kabadır (km mertebesinde yörünge
% hatası). 20 000 km menzilde bu, LOS birim vektörlerini 1e-4 mertebesinde
% etkiler, yani Tablo III'ün 4. ondalığına dokunabilir. Geometri örneği için
% yeterlidir ve MATLAB'ın belgelenmiş iş akışı da budur; daha yüksek hassasiyet
% isterseniz aynı ana ait RINEX yayın efemerisi (brdc3220.24n) kullanıp
% gnssconstellation'a GNSSFileType="RINEX" ile verin.
%
% Gerekli toolbox: Navigation, Aerospace, Satellite Communications.
% NOT: Bu betik MATLAB'da ÇALIŞTIRILMADI; bu ortamda MATLAB yok. Çıktısını
% Tablo I ile karşılaştırarak doğrulayın (bkz. aşağıdaki kontrol).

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
% Betigin kendi klasoru de yola eklenmeli: orth_stat, pair_prune, pair_mask,
% make_cands ve solve_epoch artik ayri dosyalar. Baska bir klasorden
% calistirildiginda bu satir olmazsa 'undefined function' hatasi alinir.
addpath(thisDir);
addpath(dataDir);


%% ---- Zaman ----
tle     = fullfile(dataDir, "zarya.tle");
tleData = tleread(tle);
epoch   = tleData.Epoch;              % 2024-11-17 02:15:22.521 UTC

% Senaryo epoktan 5 saat sonrasında. Makalenin Tablo I'i bu ana aittir;
% SGP4 ile 28.9 m uyuşuyor. Epoğun kendisinde fark 6165 km olur.
startTime  = epoch;
stopTime   = startTime + hours(5);    % 2024-11-17 07:15:22.521 UTC
sampleTime = 60;

%% ---- ISS konumu (Tablo I) ----
sc  = satelliteScenario(startTime, stopTime, sampleTime);
iss = satellite(sc, tle);
[ecefpos, ecefvel] = states(iss, stopTime, 'coordinateFrame', 'ecef');
ecefpos = ecefpos(:);

fprintf('ISS ECEF @ %s\n', string(stopTime, 'yyyy-MM-dd HH:mm:ss.SSS'));
fprintf('  X = %+.4e  Y = %+.4e  Z = %+.4e m\n', ecefpos);
fprintf('  Tablo I    : +2.7698e+06  -6.1860e+06  -4.4840e+05 m\n');

%% ---- GPS uyduları: GERÇEK almanak ----
almFile = fullfile(dataDir, "322.alm");
if ~isfile(almFile)
    doy = day(stopTime, 'dayofyear');
    url = sprintf(['https://www.navcen.uscg.gov/sites/default/files/gps/' ...
                   'almanac/%d/Yuma/%03d.alm'], year(stopTime), doy);
    fprintf('Almanak indiriliyor: %s\n', url);
    websave(almFile, url);
end
alm = yumaread(almFile);

% GNSSFileType ZORUNLU. Belirtilmezse gnssconstellation navigasyon verisini
% varsayilan tipe gore ayristirmaya calisir ve GNSSConstellationObject icinde
% hata verir. Gecerli degerler: "RINEX", "SEM", "YUMA", "galalmanac".
[satPos, satVel, satID] = gnssconstellation(stopTime, alm, 'GNSSFileType', 'YUMA');

% Yarıçap saçılması: gerçek almanak onlarca-yuzlerce km vermeli.
r = vecnorm(satPos, 2, 2);
fprintf('\nUydu yaricaplari: min %.1f km, maks %.1f km, sacilma %.1f km\n', ...
        min(r)/1e3, max(r)/1e3, (max(r)-min(r))/1e3);
if (max(r)-min(r)) < 1e3
    warning(['Sacilma 1 km''den kucuk. gnssconstellation muhtemelen ideal ' ...
             'modeli kullaniyor; almanak okunmamis olabilir.']);
end

%% ---- Gorunurluk ve secim kisiti ----
% BUNLAR FARKLI IKI SEY, karistirmayin:
%   maskAngle     : FIZIKSEL gorunurluk. 420 km'de Dunya limbi yerel -20.3
%                   derecede oldugu icin 0 derece gecerli bir varsayimdir, ama
%                   bir VARSAYIMDIR ve metne yazilmalidir.
%   selMinElevDeg : SECIM kisiti, bir tasarim karari. Alcak elevasyonda
%                   (a) zenite bakan antende boresight'tan ~82 derece sapma ->
%                       anten faz merkezi degisimi (PCV) cm mertebesinde ve
%                       1 m bazda ortak mod DEGIL,
%                   (b) ISS yapisindan (radyator, dizi, truss, kenetli arac)
%                       cok yolluluk: tasiyici fazda tipik 5-10 mm, en kotu
%                       lambda/4 = 48 mm.
%                   Diferansiyel troposfer/iyonosfer ISS'te sorun DEGILDIR
%                   (LOS yukari gider, limb ustunde kalir); gerekce (a) ve (b).
maskAngle     = 0;
selMinElevDeg = 10;        % <-- KARAR NOKTASI. 10 asgari, 15 daha guvenli.

% IKINCI VAKA (duyarlilik): kurali uygulamak yerine belirli PRN'leri zorla.
% Bos birakilirsa kural uygulanir ve birincil vaka uretilir.
%   Birincil vaka : forcePRN = [];          outName = 'sat.mat';
%   Medyan vaka   : forcePRN = [5 17 22];   outName = 'sat_median.mat';
% Ikisi ayri dosyaya yazilir ki birbirinin uzerine yazmasin.
forcePRN = [];
outName  = 'sat.mat';

lla = ecef2lla(ecefpos');
[az, el, vis] = lookangles(lla, satPos, maskAngle);
fprintf('%d uydu gorunur (maske %g derece).\n', nnz(vis), maskAngle);

%% ---- Uydu secimi ----
% KURAL: asgari elevasyonu selMinElevDeg'in uzerinde olan ucluler arasindan
% baz DOP'unu (sqrt(tr((U'U)^-1))) en kucuk yapani sec. Esitlik halinde PRN
% toplami kucuk olan. Kural deterministik ve argmin oldugu icin almanaktaki
% kucuk pertürbasyonlara karsi kararlidir -- medyan kurali DEGILDIR, cunku
% medyan civarinda DOP degerleri ~0.01 araliginda yogun ve siralama ziplar.
%
% NEDEN EN YUKSEK ELEVASYON DEGIL: uc uydu da yuksekteyse LOS'lar zenit
% cevresinde kumelenir ve U tekillesir. Bu almanakta o kural PRN 13/19/15'i
% seciyordu: sqrt(tr(P)) = 52.1, 1 mm fazda 73.7 mm baz hatasi.
visIdx = find(vis);
if numel(visIdx) < 3, error('Gorunur uydu sayisi 3''ten az: %d', numel(visIdx)); end
combos = nchoosek(visIdx(:)', 3);
nC     = size(combos,1);
dopAll = inf(nC,1);
minElv = zeros(nC,1);
for q = 1:nC
    idx = combos(q,:);
    Dq  = satPos(idx,:) - ecefpos';
    Uq  = Dq ./ vecnorm(Dq, 2, 2);
    sv  = svd(Uq);
    if min(sv) < 1e-3, continue; end             % neredeyse es duzlemli
    dopAll(q) = sqrt(sum(1 ./ sv.^2));           % = sqrt(tr((U'U)^-1))
    minElv(q) = min(el(idx));
end
okAll = isfinite(dopAll);
okSel = okAll & (minElv >= selMinElevDeg);
assert(any(okAll), 'Hicbir uclu kosullandirilabilir degil.');
assert(any(okSel), 'Elevasyon kisitini saglayan uclu yok (selMinElevDeg = %g).', selMinElevDeg);

fprintf(['\nDOP_b dagilimi (%d gorunur uydu, %d gecerli uclu): ' ...
         'min %.3f, medyan %.3f, maks %.1f\n'], ...
        numel(visIdx), nnz(okAll), min(dopAll(okAll)), median(dopAll(okAll)), max(dopAll(okAll)));
fprintf('  Elevasyon kisiti >= %g derece: %d uclu kaliyor, en iyisi %.3f\n', ...
        selMinElevDeg, nnz(okSel), min(dopAll(okSel)));

% SECIM: %1'lik DOP bandi icinde PRN toplamina gore deterministik secim.
% Saf argmin KIRILGANDIR: bu almanakta 10 derece maske altinda en iyi iki DOP
% 1.7699 ve 1.7719, yani %0.11 arayla. Almanagin km mertebesindeki yorunge
% hatasi LOS'lari 1e-4 etkiliyor ve bu kadar yakin degerlerde SIRALAMAYI
% ziplatabiliyor; secilen uclunun PRN kimligi girdinin sureksiz fonksiyonu
% oluyor. Band icindeki ucluler geometrik olarak esdeger (DOP farki %1'den az)
% oldugundan, aralarindan sabit bir kuralla secmek hem deterministik hem
% pertürbasyona dayanikli.
dopTol  = 0.01;
bestIn  = min(dopAll(okSel));
band    = okSel & (dopAll <= bestIn*(1 + dopTol));
cand    = find(band);
prnSum  = arrayfun(@(q) sum(idnum(satID(combos(q,:)))), cand);
[~, oP] = sortrows([prnSum, dopAll(cand)]);
qb      = cand(oP(1));
sel     = combos(qb,:);
fprintf('  %%1 bandi: %d uclu (DOP <= %.4f), PRN toplamina gore secildi\n', ...
        numel(cand), bestIn*(1 + dopTol));

% Tani: band icindeki en iyi DOP'lar ve saf argmin'in marji.
[~, o]    = sort(dopAll(cand));
top       = dopAll(cand(o(1:min(5,numel(o)))));
if numel(top) >= 2
    dopMargin = (top(2) - top(1)) / top(1);
else
    dopMargin = Inf;        % tek aday: rekabet yok, kirilganlik sorusu anlamsiz
end
fprintf('  Band icindeki en iyi %d DOP: %s\n', numel(top), strjoin(compose('%.4f', top(:)'), ', '));
fprintf('  Saf argmin marji (dop2-dop1)/dop1 = %.3f%%', 100*dopMargin);
if dopMargin < dopTol
    fprintf('  (argmin kirilgan olurdu; band kurali bunu kapatiyor)\n');
else
    fprintf('\n');
end

% Duyarlilik vakasi: makalede ikinci vaka olarak verilecek, medyan geometri.
% DIKKAT: 'cand' artik %1 BANDI; medyan aramasi onun icinde yapilamaz. Arama
% birincil secimle ayni elevasyon kisitini saglayan tum ucluler uzerinde
% (okSel) yapilir, boylece iki vaka karsilastirilabilir olur.
selIdx   = find(okSel);
medSel   = median(dopAll(okSel));
[~, im]  = min(abs(dopAll(selIdx) - medSel));
selMed   = combos(selIdx(im),:);
prnMed   = satID(selMed);
dopMed   = dopAll(selIdx(im));
fprintf(['  Duyarlilik vakasi (>= %g derece ucluleri icinde medyana en yakin, ' ...
         'medyan %.4f): PRN %s, DOP_b = %.4f\n'], ...
        selMinElevDeg, medSel, strjoin(string(prnMed(:))', '/'), dopMed);

% Zorlanmis PRN varsa kurali gecersiz kil (DOP dagilimi yine de yukarida
% raporlandi, boylece ikinci vakanin dagilim icindeki yeri gorunur kalir).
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
        warning('Zorlanan PRN''lerden en az biri gorunur kumede degil.');
    end
    Df = satPos(sel,:) - ecefpos';
    Uf = Df ./ vecnorm(Df, 2, 2);
    svf = svd(Uf);
    fprintf(['\n  ZORLANMIS SECIM: PRN %s, DOP_b = %.4f, en dusuk elevasyon ' ...
             '%.2f derece\n'], strjoin(string(forcePRN(:))', '/'), ...
            sqrt(sum(1./svf.^2)), min(el(sel)));
end

% S1,S2,S3 sirasi: PRN artan (almanaktan bagimsiz, deterministik)
[~, ordP] = sort(idnum(satID(sel)));
sel = sel(ordP);
s1e = satPos(sel(1),:);
s2e = satPos(sel(2),:);
s3e = satPos(sel(3),:);
prn = satID(sel);

fprintf('\nSecilen uydular (PRN artan sirada):\n');
for k = 1:3
    fprintf('  PRN %-3s %6.2f deg   [%+.6e %+.6e %+.6e]  r = %.3f km\n', ...
            string(prn(k)), el(sel(k)), satPos(sel(k),:), norm(satPos(sel(k),:))/1e3);
end

Dsel = satPos(sel,:) - ecefpos';
Usel = Dsel ./ vecnorm(Dsel, 2, 2);
svSel = svd(Usel);
dopSel = sqrt(sum(1 ./ svSel.^2));
fprintf(['\nGeometri: det U = %+.4f, DOP_b = %.4f, cond(U) = %.2f\n' ...
         '  1 mm gurultude beklenen RMS baz hatasi = %.2f mm ' ...
         '(eski makale geometrisi: 3.11 -> 4.39 mm)\n'], ...
        det(Usel), dopSel, svSel(1)/svSel(3), sqrt(2)*dopSel);
fprintf('  U (makaleye basilacak, tam hassasiyet):\n');
for r = 1:3, fprintf('    %+.6f  %+.6f  %+.6f\n', Usel(r,:)); end

%% ---- Tutum ----
% 3(5deg)-1(7deg)-3(2deg), gövde çerçevesi ECEF'e göre. Degistirmeyin:
% makalenin Tablo IV'u yalnizca R_EB = BE' ile tutarli.
BE = angle2dcm(5*pi/180, 7*pi/180, 2*pi/180, 'ZYX');
assert(abs(det(BE) - 1) < 1e-12, 'BE uygun bir donme degil');

%% ---- Kaynak bilgisiyle kaydet ----
% Hakemin tablolari dogrulayabilmesinin tek yolu bu. Eski sat.mat'in sessizce
% bayatlamasinin sebebi tam olarak bu alanlarin olmamasiydi.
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

% m > 3 uzantisi icin: gorunur uydularin TAMAMININ ECEF konumlari ve birim
% LOS vektorleri. Uc uydulu alt kumede tamsayilar sabitlendikten sonra kalan
% m-3 uydu dogrulama icin kullaniliyor (bkz. pcv_sensitivity.m yanindaki
% validate_extra.m). Eski sat.mat dosyalarinda bu alanlar yok.
vis_pos = satPos(visIdx,:);                       % (m x 3) ECEF [m]
vis_los = (vis_pos - ecefpos(:)');
vis_los = vis_los ./ vecnorm(vis_los, 2, 2);      % (m x 3) birim LOS
% Secilen uclu, vis listesinde hangi satirlarda?
sel_in_vis = arrayfun(@(q) find(visIdx == q, 1), sel(:));
sens_prn    = prnMed;
sens_dop    = dopMed;
matlab_ver  = version;
try, tb_ver = struct2cell(ver); tb_ver = tb_ver(:)'; catch, tb_ver = {}; end

% Almanagin SHA-256'si: farkli gun indirilirse sessizce farkli tablo cikmasin.
alm_sha256 = '';
try
    fid = fopen(almFile, 'r'); bytes = fread(fid, inf, '*uint8'); fclose(fid);
    md  = java.security.MessageDigest.getInstance('SHA-256');
    alm_sha256 = lower(reshape(dec2hex(typecast(md.digest(bytes), 'uint8'))', 1, []));
    fprintf('\nAlmanak SHA-256: %s\n', alm_sha256);
catch
    warning('SHA-256 hesaplanamadi; almanagin surumunu elle not edin.');
end

save(fullfile(dataDir,outName), 's1e','s2e','s3e','ecefpos','BE', ...
     'gen_time','gen_script','gen_alm','frame','sat_prn','sel_rule', ...
     'mask_angle','sel_min_elev','dop_b','dop_top5','dop_margin','dop_median', ...
     'vis_prn','vis_pos','vis_los','sel_in_vis', ...
     'sens_prn','sens_dop','alm_sha256','matlab_ver','dop_tol','dop_median_sel');
fprintf('%s kaydedildi (kaynak bilgisiyle birlikte).\n', outName);
fprintf('MATLAB: %s\n', matlab_ver);

%% ---- Kontrol ----
% Tablo I ile farki birkac yuz metreyi asmamali. Asiyorsa zaman ya da
% yayilim modeli farklidir; devam etmeden once bunu cozun.
d = norm(ecefpos - [2.7698e6; -6.1860e6; -0.4484e6]);
fprintf('Tablo I ile fark: %.1f m\n', d);
if d > 1e3
    warning('Tablo I ile fark 1 km''den buyuk. Zamani ve yayilim modelini kontrol edin.');
end

%% ======================================================================
function n = idnum(v)
%IDNUM  satID'yi sayiya cevirir. gnssconstellation surume gore sayisal PRN
% ya da "G19" gibi metin dondurebilir; ikisini de kaldirir.
n = str2double(regexprep(string(v), '[^0-9]', ''));
n(isnan(n)) = 0;
n = n(:);
end
