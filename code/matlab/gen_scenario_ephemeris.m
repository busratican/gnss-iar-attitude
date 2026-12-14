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

fprintf('ISS ECEF @ %s\n', datestr(stopTime,'yyyy-mm-dd HH:MM:SS.FFF'));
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

%% ---- Görünürlük ----
lla       = ecef2lla(ecefpos');
maskAngle = 0;
[az, el, vis] = lookangles(lla, satPos, maskAngle);
fprintf('%d uydu gorunur (maske %d derece).\n', nnz(vis), maskAngle);

% SECIM KURALI: gorunur uydular arasindan baz DOP'unu en kucuk yapan ucluyu
% ara. Makalede secim kurali yazili degildi; hakem bunu soruyor, dolayisiyla
% kural burada tanimlanip metne de yazilmalidir.
%
% NEDEN EN YUKSEK ELEVASYON DEGIL: "en yuksek elevasyonlu uc uydu" kurali kotu
% geometri verir. Uc uydu da yuksekteyse bakis dogrultulari zenit cevresinde
% kumelenir ve U tekillesmeye yaklasir. Bu almanakta o kural PRN 13/19/15'i
% (63/55/37 derece) seciyordu: det U = -0.024, sqrt(tr(P)) = 52.1, yani 1 mm
% gurultude beklenen RMS baz hatasi 73.7 mm. Makalenin orijinal geometrisinde
% 11.4 derecelik ALCAK bir uydu vardi ve sqrt(tr(P)) = 3.11 idi.
visIdx = find(vis);
nv     = numel(visIdx);
if nv < 3, error('Gorunur uydu sayisi 3''ten az: %d', nv); end
combos = nchoosek(1:nv, 3);
dopAll = inf(size(combos,1), 1);
for q = 1:size(combos,1)
    idx = visIdx(combos(q,:));
    Dq  = satPos(idx,:) - ecefpos';
    Uq  = Dq ./ vecnorm(Dq, 2, 2);
    if abs(det(Uq)) < 1e-6, continue; end        % neredeyse es duzlemli
    dopAll(q) = sqrt(trace(inv(Uq'*Uq)));
end
[bestDop, qb] = min(dopAll);
finite_dop = dopAll(isfinite(dopAll));
fprintf(['\nDOP_b dagilimi (%d gorunur uydunun %d uclusu): ' ...
         'min %.3f, medyan %.3f, maks %.1f\n'], ...
        nv, numel(finite_dop), bestDop, median(finite_dop), max(finite_dop));

% Secilen ucluyu elevasyona gore azalan sirada yaz (S1, S2, S3 sirasi tanimli olsun)
sel        = visIdx(combos(qb,:));
[~, ordEl] = sort(el(sel), 'descend');
sel        = sel(ordEl);
s1e = satPos(sel(1),:);
s2e = satPos(sel(2),:);
s3e = satPos(sel(3),:);
prn = satID(sel);

fprintf('\nSecilen uydular (PRN / elevasyon):\n');
for k = 1:3
    fprintf('  PRN %-3s %6.2f deg   [%+.4e %+.4e %+.4e]  r = %.3f km\n', ...
            string(prn(k)), el(sel(k)), satPos(sel(k),:), norm(satPos(sel(k),:))/1e3);
end

% Secilen geometrinin kalitesi. Makalenin eski degeri sqrt(tr(P)) = 3.11 idi.
Dsel = satPos(sel,:) - ecefpos';
Usel = Dsel ./ vecnorm(Dsel, 2, 2);
Psel = inv(Usel)*inv(Usel)';
fprintf(['\nGeometri: det U = %+.4f, sqrt(tr(P)) = %.4f, cond(U) = %.2f\n' ...
         '  1 mm gurultude beklenen RMS baz hatasi = %.2f mm ' ...
         '(eski makale geometrisi: 3.11 -> 4.39 mm)\n'], ...
        det(Usel), sqrt(trace(Psel)), cond(Usel), sqrt(2*trace(Psel)));
if sqrt(trace(Psel)) > 10
    warning('Geometri kotu kosullanmis. Secim kuralini gozden gecirin.');
end

%% ---- Tutum ----
% 3(5deg)-1(7deg)-3(2deg), gövde çerçevesi ECEF'e göre. Degistirmeyin:
% makalenin Tablo IV'u yalnizca R_EB = BE' ile tutarli.
BE = angle2dcm(5*pi/180, 7*pi/180, 2*pi/180, 'ZYX');
assert(abs(det(BE) - 1) < 1e-12, 'BE uygun bir donme degil');

%% ---- Kaynak bilgisiyle kaydet ----
% Bu alanlar, dosyanin hangi senaryodan geldigini belgeler. Eski sat.mat'in
% bayatlamasinin sebebi tam da bu bilginin olmamasiydi.
gen_time   = stopTime;
gen_script = mfilename('fullpath');
gen_alm    = almFile;
frame      = 'ECEF (WGS84), SGP4 via satelliteScenario';
sat_prn    = prn;

save(fullfile(dataDir,'sat.mat'), 's1e','s2e','s3e','ecefpos','BE', ...
     'gen_time','gen_script','gen_alm','frame','sat_prn');
fprintf('\nsat.mat kaydedildi (kaynak bilgisiyle birlikte).\n');

%% ---- Kontrol ----
% Tablo I ile farki birkac yuz metreyi asmamali. Asiyorsa zaman ya da
% yayilim modeli farklidir; devam etmeden once bunu cozun.
d = norm(ecefpos - [2.7698e6; -6.1860e6; -0.4484e6]);
fprintf('Tablo I ile fark: %.1f m\n', d);
if d > 1e3
    warning('Tablo I ile fark 1 km''den buyuk. Zamani ve yayilim modelini kontrol edin.');
end
