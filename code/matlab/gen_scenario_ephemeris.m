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

% Secim kurali: gorunur uydular arasindan en yuksek elevasyonlu UC tanesi.
% (Makalede secim kurali yaziLi degildi; hakem M-maddesi bunu soruyor.
%  Burada acik bir kural tanimlanip makaleye de yazilmalidir.)
visIdx            = find(vis);
[~, ord]          = sort(el(visIdx), 'descend');
sel               = visIdx(ord(1:3));
s1e = satPos(sel(1),:);
s2e = satPos(sel(2),:);
s3e = satPos(sel(3),:);
prn = satID(sel);

fprintf('\nSecilen uydular (PRN / elevasyon):\n');
for k = 1:3
    fprintf('  %s  %6.2f deg   [%+.4e %+.4e %+.4e]\n', ...
            string(prn(k)), el(sel(k)), satPos(sel(k),:));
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
