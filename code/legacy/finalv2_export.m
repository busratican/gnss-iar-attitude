
%% Final:

%% GNSS Attitude Determination - 4 Antennas (Three baseline vectors) and 3 GPS satellites
clc;
clear all;
syms a b c d e f g h i real
AA=[a b c;d e f;g h i]
cross([a d g],[b e h])

%% Load GPS sat and receiver  position from sat.mat file
load('sat.mat')

%% Center of mass position of the receiver in ECEF coordinate system
B0_e=ecefpos;

%% We assume satellite orientation matrix (example DCM) is known 3\left(5^0 \right)-1\left(7^0 \right)-3\left(2^0 \right) body frame relative to ECEF frame
R_EB =BE';
R_BE=BE;

%% Calculate wavelenght for L1 signal
L1=1575.42e6;
lambda=physconst('LightSpeed')/L1

%% Receiver antennas positions in Body Frame (Antenna 1 is origin)
A0_b = [0; 0; 0];
A1_b = [1; 0; 0];
A2_b = [0; 1; 0]; 
A3_b = [0; 0; 1];

%% Receiver antennas positions in ECEF Frame
A0_e = B0_e+R_EB*A0_b;
A1_e = B0_e+R_EB*A1_b;
A2_e = B0_e+R_EB*A2_b; 
A3_e = B0_e+R_EB*A3_b;

%% Calculate A10-A20-A30 baseline vectors in body frame
A10_b=A1_b-A0_b;
A20_b=A2_b-A0_b;
A30_b=A3_b-A0_b;

%% Calculate A10-A20-A30 baseline vectors in ECEF frame
A10_e =R_EB * A10_b
A20_e =R_EB * A20_b 
A30_e =R_EB * A30_b

%% c) Calculate unit line-of-sight (LOS) vectors from S/C to GPS satellites in ECEF
%LOS1-LOS2-LOS3
s1_e=s1e';
los1e =s1_e-B0_e;  
los1e_u=los1e/norm(los1e)
s2_e=s2e';
los2e =s2_e -B0_e;  
los2e_u=los2e/norm(los2e)
s3_e=s3e';
los3e =s3_e -B0_e;  
los3e_u=los3e/norm(los3e)
%Antennas to Satellites distances and lambda numbers
%S1
NA0_1F=norm((s1_e-A0_e)/lambda);
NA0_1N=floor(NA0_1F)
NA0_1K=NA0_1F-NA0_1N

NA1_1F=norm((s1_e-A1_e)/lambda);
NA1_1N=floor(NA1_1F)
NA1_1K=NA1_1F-NA1_1N

NA2_1F=norm((s1_e-A2_e)/lambda);
NA2_1N=floor(NA2_1F)
NA2_1K=NA2_1F-NA2_1N

NA3_1F=norm((s1_e-A3_e)/lambda);
NA3_1N=floor(NA3_1F)
NA3_1K=NA3_1F-NA3_1N
%S2
NA0_2F=norm((s2_e-A0_e)/lambda);
NA0_2N=floor(NA0_2F)
NA0_2K=NA0_2F-NA0_2N

NA1_2F=norm((s2_e-A1_e)/lambda);
NA1_2N=floor(NA1_2F)
NA1_2K=NA1_2F-NA1_2N

NA2_2F=norm((s2_e-A2_e)/lambda);
NA2_2N=floor(NA2_2F)
NA2_2K=NA2_2F-NA2_2N

NA3_2F=norm((s2_e-A3_e)/lambda);
NA3_2N=floor(NA3_2F)
NA3_2K=NA3_2F-NA3_2N
%S3
NA0_3F=norm((s3_e-A0_e)/lambda);
NA0_3N=floor(NA0_3F)
NA0_3K=NA0_3F-NA0_3N

NA1_3F=norm((s3_e-A1_e)/lambda);
NA1_3N=floor(NA1_3F)
NA1_3K=NA1_3F-NA1_3N

NA2_3F=norm((s3_e-A2_e)/lambda);
NA2_3N=floor(NA2_3F)
NA2_3K=NA2_3F-NA2_3N

NA3_3F=norm((s3_e-A3_e)/lambda);
NA3_3N=floor(NA3_3F)
NA3_3K=NA3_3F-NA3_3N

%% LOS in ECEF
%calculate a-d-g  usin A10_e
v1=[a;d;g];
vpa(dot(v1,los1e_u),4)
DeltaL=dot(A10_e,los1e_u)
DeltaC=DeltaL/lambda
fazdelta=NA1_1F-NA0_1F
vpa(dot(v1,los2e_u),4)
DeltaL=dot(A10_e,los2e_u)
DeltaC=DeltaL/lambda
fazdelta=NA1_2F-NA0_2F
vpa(dot(v1,los3e_u),4)
DeltaL=dot(A10_e,los3e_u)
DeltaC=DeltaL/lambda
fazdelta=NA1_3F-NA0_3F

%% Matrix
A=[-0.3223  -0.8723  0.3676
    -0.00367  -0.6981  -0.716
    -0.4131  -0.3405  -0.8447];
x=[-2.3069
    0.1221
    -1.7601]
b=(A\x)*lambda
Ai=inv(A)
b2=Ai*x*lambda
norm(b)

%% Search
ref=1;
for n1=-2:0    
    for n2=-1:1        
        for n3=-1:1
           if n1<0 
               n1f=-0.3069;               
           else
              n1f=0.3069;  
           end
           if n2<0 
               n2f=-0.1221;
           else
              n2f=0.1221;  
           end
           if n3<0 
               n3f=-0.7601;
           else
              n3f=0.7601; 
           end
           bv=(Ai*[n1+n1f;  n2+n2f;  n3+n3f])*lambda;
           rn=1-norm(bv)
           if abs(rn)<ref
           n1
           n2
           n3
           ref=rn
           end
        end
    end
end

