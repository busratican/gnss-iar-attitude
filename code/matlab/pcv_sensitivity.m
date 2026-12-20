% PCV_SENSITIVITY  Tablo VII: uydu-anten basina determinist sapmaya duyarlilik.
%
% Tablo VI'daki iki modellenmemis terimi (diferansiyel faz merkezi degisimi
% 1-3 mm, yapisal cok yol 5-20 mm) yontemin uzerinde sinar. Kanal sapmasindan
% farki: bu sapma tek farkta sonmuyor ve uc baza ortak degil.
%
% Ayrica cozucuye yanlis sigma soylendiginde ne oldugunu olcer: esigi
% calistirmak icin sigma sismesi gerekiyor ve o noktada "ayarlanmamis esik"
% iddiasi kosullu hale geliyor.
%
% Kosum: code/matlab icinden  >> pcv_sensitivity
thisDir = fileparts(mfilename('fullpath'));
if isempty(thisDir), thisDir = pwd; end
addpath(thisDir); addpath(fullfile(thisDir,'..','data'));
load(fullfile(thisDir,'..','data','sat.mat'));
load(fullfile(thisDir,'..','data','noise_s1.mat'));
cfg.L=1.0; cfg.lambda=299792458/1575.42e6; cfg.alpha=0.001; cfg.dof=6;
cfg.thr=22.4577444848; cfg.k_pre=sqrt(cfg.thr); cfg.k_bound=4;
cfg.pairs=[1 1;1 2;1 3;2 2;2 3;3 3];
cfg.Pm=[2 1 1;1 2 1;1 1 2]; cfg.alpha_pair=1e-6; cfg.thr_pair=23.9281269766;

geo.B0=ecefpos(:); S=[s1e(:)';s2e(:)';s3e(:)']; D=S-geo.B0';
geo.U=D./sqrt(sum(D.^2,2)); R_true=BE'; geo.bl_true=cfg.L*R_true;
Ab=[zeros(3,1),cfg.L*eye(3)]; Ae=geo.B0+R_true*Ab;
geo.phi=zeros(3,4);
for k=1:4, geo.phi(:,k)=sqrt(sum((S-Ae(:,k)').^2,2))/cfg.lambda; end
geo.y_true=-(geo.phi(:,2:4)-geo.phi(:,1));
geo.bound=cfg.L/cfg.lambda; geo.P=inv(geo.U)*inv(geo.U)';
nmin=floor(-geo.bound)-1; nmax=ceil(geo.bound)+1; v=nmin:nmax;
[g1,g2,g3]=ndgrid(v,v,v); geo.Ngrid=[g1(:)';g2(:)';g3(:)'];
N=300; sig_true=1e-3;

% PCV benzeri desen: 3 uydu x 4 anten, anten 1 = 0, +/- dagilim
pat=[+1 -1 +1; -1 +1 +1; +1 +1 -1];   % 3x3 (anten 2..4)
function r=runcase(N,geo,cfg,Ecube,sig_true,bias_mm,pat,sig_told)
  lam=cfg.lambda; c=0; u=0; pf=0; Ts=[]; errs=[];
  sm=sig_told; cfg2=cfg;
  for mc=1:N
    ph=geo.phi+(sig_true/lam)*Ecube(:,:,mc);
    if bias_mm>0, ph(:,2:4)=ph(:,2:4)+(bias_mm*1e-3/lam)*pat; end
    y=-(ph(:,2:4)-ph(:,1));
    SigN=kron(cfg.Pm,geo.P); S6=cell(3,3);
    for a=1:3, for b=a+1:3
      ix=[3*a-2:3*a, 3*b-2:3*b]; S6{a,b}=sm^2*SigN(ix,ix);
    end, end
    frac=y-floor(y); truthN=round(geo.y_true-frac);
    o=solve_epoch(y,geo,cfg2,sm,SigN,S6,truthN);
    if ~o.ok, continue; end
    c=c+o.correct; u=u+(o.nPass==1);
    if o.nPass==1 && ~o.correct, pf=pf+1; end
    if isfinite(o.T_truth), Ts(end+1)=o.T_truth; end
    errs(end+1)=o.err_mm;
  end
  r=struct('correct',c/N,'unique',u/N,'P_f',pf/N,'Tbar',mean(Ts),'med',median(errs));
end

printf('\n=== (b) PCV benzeri sapma, cozucuye dogru sigma (1 mm) soyleniyor ===\n');
printf('%10s %9s %9s %7s %8s %11s\n','sapma[mm]','correct','unique','P_f','T_bar','medyan[mm]');
for b=[0 0.25 0.5 1.0 1.5 2.0 3.0]
  r=runcase(N,geo,cfg,E,sig_true,b,pat,1e-3);
  printf('%10.2f %9.3f %9.3f %7.3f %8.2f %11.2f\n',b,r.correct,r.unique,r.P_f,r.Tbar,r.med);
end

printf('\n=== (c)+(d) 2 mm ve 5 mm PCV, cozucuye soylenen sigma degisiyor ===\n');
printf('%8s %10s %9s %9s %7s %8s %11s %12s\n','PCV[mm]','soylenen','correct','unique','P_f','T_bar','medyan[mm]','teori[mm]');
for b=[2.0 5.0]
  for st=[1 2 3 5]*1e-3
    r=runcase(N,geo,cfg,E,sig_true,b,pat,st);
    printf('%8.1f %10.0f %9.3f %9.3f %7.3f %8.2f %11.2f %12.2f\n', ...
      b,st*1e3,r.correct,r.unique,r.P_f,r.Tbar,r.med,sqrt(2)*st*1e3*1.7699);
  end
end
