
%% Example 3nn:

%% We will calculate carrier phases in ECI frame for an TLT epoch for Zarya (ISS)
clc;
clear all;

%% Calculate epoch date from TLE file zarya.tle
tle = "zarya.tle";
tleData = tleread(tle);
epoch=tleData.Epoch

%% Define the UTC time for which you want to calculate the position
startTime=epoch ;
stopTime = startTime + hours(5);
sampleTime = 60;

%% Create a satellite scenario
sc = satelliteScenario(startTime,stopTime,sampleTime);

%% Add the Zarya using the TLE data
iss = satellite(sc, tle);

%% Calculate the position of the Zarya in ECI frame at the specified UTC time
[ecipos, ecivel] = states(iss, stopTime);

%% Calculate the position of the Zarya in ECEF at the specified UTC time
[ecefpos, ecefvel] = states(iss, stopTime,'coordinateFrame','ecef');
ecefpos

%% Get the position of the Zarya in Geodetic frame at the specified UTC time

%% where latitude and longitude are degrees and altitude is the height above the surface of the Earth in meters.
[geopos, geovel] = states(iss, stopTime,'coordinateFrame','geographic');

%% Calculate wavelenght for L1 signal
L1=1575.42e6;
lambda=physconst('LightSpeed')/L1

%% Step 2: GNSS satellites

%% Calculate the GNSS satellite positions for the stop time in Earth-fixed (ECEF) coordinate system in meters, specified as an N-by-3 matrix of scalars.

%% N is the number of satellites in the constellation. Velocity units [m/s]
[satPos,satVel] = gnssconstellation(stopTime);
%disp(satPos);

%% Enter mask angle as 0 degree
maskAngle = 0;

%% Find visible GPS satellites to Zarya
[az,el,vis] = lookangles(geopos',satPos,maskAngle);
%fprintf('%d satellites visible at %s.
',nnz(vis),stopTime);
%skyplot(az,abs(el)) ;

%% First 4 visible GPS satellites are 2-5-6-7

%% 4 satellite positions in ECEF frame
s1e=[satPos(2,:)]
s2e=[satPos(5,:)]
s3e=[satPos(6,:)]
%s4e=[satPos(7,:)];

%% Receiver antenna positions on body frame
A0_B=[0 0 0]';
A1_B=[1 0 0]';
A2_B=[0 1 0]';
A3_B=[0 0 1]';

%% Baseline vectors in body frame
BL21_B=A2_B-A1_B;
BL2_B=A2_B;
BL3_B=A3_B;

%% We assume satellite orientation matrix (example DCM) is known

%% 3\left(5^0 \right)-1\left(7^0 \right)-3\left(2^0 \right) body frame relative to ECEF frame
BE =angle2dcm(5*pi/180,7*pi/180,2*pi/180,'ZYX') 
EB=BE'

%% Convert receiver antenna positions from Body frame to ECEF frame
A0_E=ecefpos;
A1_E=(EB*A1_B+ecefpos);
A2_E=(EB*A2_B+ecefpos);
A3_E=(EB*A3_B+ecefpos);
BL21_E=A2_E-A1_E;

%% L1 cycle counts  between 3 antennas and 3 GPS satellites
%between S1 and 4-antennas (A0-A1-A2-A3)
FL_A0_S1 = norm(s1e-A0_E)/lambda
N_A0_S1=floor(FL_A0_S1)
F_A0_S1=(FL_A0_S1-N_A0_S1)

FL_A1_S1 = norm(s1e-A1_E)/lambda
N_A1_S1=floor(FL_A1_S1)
F_A1_S1=(FL_A1_S1-N_A1_S1)

FL_A2_S1 = norm(s1e-A2_E)/lambda
N_A2_S1=floor(FL_A2_S1)
F_A2_S1=(FL_A2_S1-N_A2_S1)

FL_A3_S1 = norm(s1e-A3_E)/lambda
N_A3_S1=floor(FL_A3_S1)
F_A3_S1=(FL_A3_S1-N_A3_S1)

%between S2 and 4-antennas (A0-A1-A2-A3)
FL_A0_S2 = norm(s2e-A0_E)/lambda
N_A0_S2=floor(FL_A0_S2)
F_A0_S2=(FL_A0_S2-N_A0_S2)

FL_A1_S2 = norm(s2e-A1_E)/lambda
N_A1_S2=floor(FL_A1_S2)
F_A1_S2=(FL_A1_S2-N_A1_S2)

FL_A2_S2 = norm(s2e-A2_E)/lambda
N_A2_S2=floor(FL_A2_S2)
F_A2_S2=(FL_A2_S2-N_A2_S2)

FL_A3_S2 = norm(s2e-A3_E)/lambda
N_A3_S2=floor(FL_A3_S2)
F_A3_S2=(FL_A3_S2-N_A3_S2)

%between S3 and 4-antennas (A0-A1-A2-A3)
FL_A0_S3 = norm(s3e-A0_E)/lambda
N_A0_S3=floor(FL_A0_S3)
F_A0_S3=(FL_A0_S3-N_A0_S3)

FL_A1_S3 = norm(s3e-A1_E)/lambda
N_A1_S3=floor(FL_A1_S3)
F_A1_S3=(FL_A1_S3-N_A1_S3)

FL_A2_S3 = norm(s3e-A2_E)/lambda
N_A2_S3=floor(FL_A2_S3)
F_A2_S3=(FL_A2_S3-N_A2_S3)

FL_A3_S3 = norm(s3e-A3_E)/lambda
N_A3_S3=floor(FL_A3_S3)
F_A3_S3=(FL_A3_S3-N_A3_S3)

%% Calculate LOS Unit Vectors
LOS1 = s1e' - ecefpos; % Vector from Ant 0 to Sat
LOS1_u=LOS1/norm(LOS1)
LOS2 = s2e'-ecefpos;
LOS2_u=LOS2/norm(LOS2)
LOS3 = s3e'-ecefpos;
LOS3_u=LOS3/norm(LOS3)

%% Baseline vectors in ECEF frame providing we know the BE
% BL1_E=EB*BL1_B
% BL2_E=EB*BL2_B
% BL3_E=EB*BL3_B

%% Calculate cycle fractions of baselines if we know the BE
(FL_A2_S1-FL_A1_S1)
dot(BL21_E,LOS1_u)/lambda
% (FL_A2_S1-FL_A0_S1)
% dot(LOS1_u,BL2_E)/lambda

%% Range diff
save('sat.mat','s1e','s2e','s3e','ecefpos','BE')
