clc
clear all

%CubeSat 12U

m=20; %mass [kg]
depth = 0.34; % [m]
width = 0.224; % [m]
height = 0.124; % [m]

%Ix=(1/12)*m*(depth^2+height^2); %Inertia around x-axis [kg/m^2]
%Iy=(1/12)*m*(depth^2+width^2);  %Inertia around y-axis [kg/m^2]
%Iz=(1/12)*m*(width^2+height^2); %Inertia around z-axis [kg/m^2]

Ix=0.1093;
Iy=0.2183;
Iz=0.2763;

I=[Ix,0,0;0,Iy,0;0,0,Iz]; % Inertia matrix

%Initial condition

G=6.67e-11; %Gravitational Constant
w_earth = (15*pi/180)/3600; %Earth rotation speed
Mt=5.977e24; %Mass Earth
R=6771e3;%Earth radius
n=sqrt((G*Mt)/R^3);
w0=[5;4;n];
w_t_detumbling=[0;0;0];%w target detumbling
w_t_skew=[0;0;n];%w target skew
e=0.3; %Excentricity
a=10540e3; %Semi-major axis
i=0; %Inclinaison
rp=[a*(1-e),0,0]; %periaxis in LVLH
mu_earth = astroConstants(13); 
vp=[0,sqrt((mu_earth*(1+e))/(a*(1-e))),0];
rs=1.496e11; %1 UA
eps = 23.45*pi/180; %angle between ecliptic and equator 
ns=2*pi/(365.25*24*60*60); %Période
c=3e8; %Light velocity
Fs=1358; %Solar radiation [W.m^-2]
P=Fs/c; 
A0=eye(3,3);

T_detumbling=400;%[s]
k_det=[-4*Ix/T_detumbling;-4*Iy/T_detumbling;-4*Iz/T_detumbling];


dgrf = [
    1 0 -29404.8e-9    0;
    1 1 -1450.9e-9     4652.5e-9;
    2 0 -2499.6e-9     0;
    2 1  2982.0e-9    -2991.6e-9;
    2 2  1677.0e-9     -734.6e-9;
    3 0  1363.2e-9     0;
    3 1 -2381.2e-9     -82.1e-9;
    3 2  1236.2e-9      241.9e-9;
    3 3   525.7e-9     -543.4e-9
];

nB = [+1 0 0;
    0 +1 0;
    -1 0 0;
    0 -1 0;
    0 0 +1;
    0 0 -1;
    +1 0 0;
    -1 0 0;
    0 +1 0;
    0 -1 0];

rho_s = [0.5; 0.5; 0.5; 0.5; 0.5; 0.5; 0.1; 0.1; 0.1; 0.1];
rho_d = [0.1; 0.1; 0.1; 0.1; 0.1; 0.1; 0.1; 0.1; 0.1; 0.1];
A     = [6e-2; 6e-2; 6e-2; 6e-2; 4e-2; 4e-2; 12e-2; 12e-2; 12e-2; 12e-2];

r_CM = [+0.10 0 0;
    0 +0.10 0;
    -0.10 0 0;
    0 -0.10 0;
    0 0 +0.15;
    0 0 -0.15;
    0 +0.45 0;
    0 -0.45 0;
    0 +0.45 0;
    0 -0.45 0];

% Estimated reference perturbations

GG_ref_max=(3*G*Mt*abs(max(I(:))-min(I(:))))/(2*R^3); %gravity gradient max 
T_ref_max=P.*A.*(1+rho_s).*(sqrt(sum(nB.^2,2))-sqrt(sum(r_CM.^2,2))); %Solar rad max

%Sensors

%Magnetometer
%https://cubesatshop.com/product/magnetometer-compact-and-deployable/

delta_1=-0.5+rand;
delta_2=-0.5+rand;
delta_3=-0.5+rand;

b_m_1=(-1+rand*2)*10^-6; %bias x-axis
b_m_2=(-1+rand*2)*10^-6; %bias y-axis
b_m_3=(-1+rand*2)*10^-6; %bias z-axis

M_magn = eye(3,3) + [0,-delta_3,delta_2;delta_3,0,-delta_1;-delta_2,delta_1,0].*pi/180; %Misalignement Matrix
S_t = 1/5; %sample time
nb = 50e-9; %noise  density Magn 
BW_M = 1/(2*S_t); % Effective Bandwidth Magn
m_r_magn = 1600e-6; % Measure range magn
quantization_magn = m_r_magn/2^16; %16_bits supposition

%Sun sensor
%https://www.aac-clyde.space/what-we-do/space-products-components/adcs/ss200

FOV=180*pi/180;
Ts = 1/5; %sample time
D = 0.3*(pi/180); %noise density
D_sun = D/sqrt(2*Ts);
b_sx=deg2rad((-1+rand*2)*0.3); %bias x
h=0.0035; %
m_r_sun = pi; % Measure range magn
quant_sun = m_r_sun/2^16; %16_bits supposition

% Misalignment matrix for sun sensor
dis = (-1 + 2*rand(1,3))*deg2rad(0.01);
M_sun = eye(3) - [0,-dis(3),dis(2);dis(3),0,-dis(1);-dis(2),dis(1),0];

% Gyroscope 
% Fiber optic gyro (FOG) KVH DSP-1750

dis1 = (-1 + 2*rand(1,3))*deg2rad(0.01);
M_gyro = eye(3) - [0,-dis1(3),dis1(2);dis1(3),0,-dis1(1);-dis1(2),dis1(1),0];
ARW=deg2rad(0.013)/sqrt(3600); %Angular random walk, white noise
RRW= deg2rad(0.05)/(3600)^(1.5); %Rate random walk, bias
gyro_scale=deg2rad(500); %[°/s] scale of gyro 
quant_gyro=2*gyro_scale/2^16; %16 bits supposition

%Attitude q-method

a_s=1/deg2rad(0.3);
a_m=1/deg2rad(1);
as=a_s/(a_s+a_m); %Vector of weight sun component
am=a_m/(a_s+a_m); %Vector of weight magn component 


%simulation 

set_param('lab','SolverType','Fixed-step');
set_param('lab','Solver','ode5');
set_param('lab','FixedStep','0.05');
set_param('lab','StopTime','1000');
simout=sim('lab');
t=simout.tout;
w=simout.w; % Body angular velocity
A_BN=simout.A_BN; % DCM
A_LN=simout.A_LN; 
Att_err=simout.Att_err; % S/C Attitude error
Ang_vel_err=simout.Ang_vel_err; % Angular velocity error
R_sun_body=simout.R_sun_body; % Sun in body frame
R_body=simout.R_body; % S/C in body frame
true_anomaly=simout.true_anomaly;
Magn_torque = simout.Magn_torque;
Torque_solar_rad=simout.Torque_solar_rad;
Gravity_Gradient=simout.Gravity_Gradient;
A_BN_eul=simout.A_BN_eul;
%Mc=simout.MC; %Moment controlled
%Mr=simout.Mr; %Moment wheel
Fi_TSR=simout.Fi_TSR; %Force resulting of solar radiation on each face of s/c
r_inertial=simout.r_inertial;
Magn_calc=simout.Magn_calc;
Magn_real=simout.Magn_real;
%Theta=simout.Theta;
%Phi=simout.Phi;
%Phi_max=max(squeeze(Phi(1,1,:)))*180/pi;
%Psi=simout.Psi;
%Psi_max=max(squeeze(Psi(1,1,:)))*180/pi;
S_sun_b=simout.S_Sun_b;
sun_b=simout.Sun_b;
A_BN_S=simout.A_BN_S;
Att_err_sensor=simout.Att_err_sensor; %Attitude computed error
w_sensor=simout.w_sensor;

Ky=(Iz-Iy)/Ix; %Kyaw
Kr=(Iz-Ix)/Iy; %Kroll
Kp=(Iy-Ix)/Iz; %Kpitch

A_c=[0,(1-Ky)*n,0,-Ky*n^2,0,0;
    (Kr-1)*n,0,0,0,-4*Kr*n^2,0;
    0,0,0,0,0,-3*Kp*n^2;
    1/2,0,0,0,0,0;
    0,1/2,0,0,0,0;
    0,0,1/2,0,0,0];

B_c=[1/Ix 0 0;
     0 1/Iy 0;
     0 0 1/Iz;
     0 0 0;
     0 0 0;
     0 0 0];

Q = [1/10000 0 0 0 0 0;
     0 1/10000 0 0 0 0;
     0 0 1/10000 0 0 0;
     0 0 0 1/1000 0 0;
     0 0 0 0 1/1000 0 ;
     0 0 0 0 0 1/1000];

R = [10 0 0;
     0 10 0;
     0 0 10];

P=lqr(A_c,B_c,Q,R);




%Sat_prop = table( ...
 %   {'Body1'; 'Body2'; 'Body3'; 'Body4'; 'Body5'; 'Body6'; ...+
  %   'Panel1'; 'Panel2'; 'Panel3'; 'Panel4'}, ...
   % {[+1 0 0]; [0 +1 0]; [-1 0 0]; [0 -1 0]; [0 0 +1]; [0 0 -1]; ...
    % [+1 0 0]; [-1 0 0]; [0 +1 0]; [0 -1 0]}, ...
    %[0.5; 0.5; 0.5; 0.5; 0.5; 0.5; 0.1; 0.1; 0.1; 0.1], ...-
    %[0.1; 0.1; 0.1; 0.1; 0.1; 0.1; 0.1; 0.1; 0.1; 0.1], ...
    %[6e-2; 6e-2; 6e-2; 6e-2; 4e-2; 4e-2; 12e-2; 12e-2; 12e-2; 12e-2], ...
    %{[+0.10 0 0]; [0 +0.10 0]; [-0.10 0 0]; [0 -0.10 0]; ...:
    % [0 0 +0.15]; [0 0 -0.15]; [0 +0.45 0]; [0 -0.45 0]; [0 +0.45 0]; [0 -0.45 0]}, ...
    %'VariableNames', {'Face','nB','rho_s','rho_d','A','r_CM'});

 

%function TSR = Tsr(Sat_prop,R_sun_body,P)
%TSR=zeros(1,3,size(R_sun_body,3));
%for i = 1:size(R_sun_body,3)
 %   F=zeros(1,3,10);
  %  for j = 1:size(Sat_prop.Face,1)
   %     if dot(R_sun_body(:,:,i).',Sat_prop.nB{j})<0
    %        F(:,:,j)=zeros(1,3);
     %   else
      %      F(:,:,j)=-P*Sat_prop.A(j)*dot(R_sun_body(:,:,i).',Sat_prop.nB{j})*((1-Sat_prop.rho_s(j)).*R_sun_body(:,:,i).'+(2*Sat_prop.rho_s(j)*dot(R_sun_body(:,:,i).',Sat_prop.nB{j})+(2/3)*Sat_prop.rho_d(j)).*Sat_prop.nB{j});
       % end
        %TSR(:,:,i)=TSR(:,:,i)+cross(Sat_prop.r_CM{j},F(:,:,j));
    %end
%end
%end


%TSR = Tsr(Sat_prop,R_sun_body,P); 
%tau_TSR=squeeze(TSR);
%tau_TSR_1=tau_TSR.';
%tau_TSR_ts=timeseries(tau_TSR_1,t);


%Figure

Magn_torque=squeeze(Magn_torque);
Torque_solar_rad=squeeze(Torque_solar_rad);
Gravity_Gradient=squeeze(Gravity_Gradient);

N_Magn=vecnorm(Magn_torque,2,1)';
N_Solar=vecnorm(Torque_solar_rad,2,1)';
N_GG=vecnorm(Gravity_Gradient,2,1)';

figure;
plot(t,N_Magn(:,1)); hold on
plot(t,N_Solar(:,1)); hold on
plot(t,N_GG(:,1));
set(gca,'YScale','log');
legend('Magnetic Perturbation','Solar radiation perturbation','Gravity Gradient perturbation');
title('Perturbations over time');
xlabel('time [s]');
ylabel('Torque [N/m]');

%R1=squeeze(Mr(1,1,:)); %moment Reaction wheel x-axis
%R2=squeeze(Mr(2,1,:)); %moment Reaction wheel y-axis
%R3=squeeze(Mr(3,1,:)); %moment Reaction wheel z-axis0

figure;
%plot(t,R1); hold on
%plot(t,R2); hold on
%plot(t,R3);
set(gca,'YScale','log');
legend('Reaction wheel x-axis','Reaction wheel y-axis','Reaction wheel z-axis');
title('wheels torque over time');
xlabel('time [s]');
ylabel('Torque [N/m]');

R_ini=squeeze(permute(r_inertial,[3,2,1]));
figure;
plot3(R_ini(:,1),R_ini(:,2),R_ini(:,3)); %orbit plot

Rmc1=squeeze(Magn_calc(1,1,:));
Rmr1=squeeze(Magn_real(1,1,:));
Rmc2=squeeze(Magn_calc(2,1,:));
Rmr2=squeeze(Magn_real(2,1,:));
Rmc3=squeeze(Magn_calc(3,1,:));
Rmr3=squeeze(Magn_real(3,1,:));

% Calculated Magn fields
figure; 
plot(t,Rmc1(:,1)); hold on
plot(t,Rmc2(:,1)); hold on
plot(t,Rmc3(:,1));
xlabel('time [s]');
legend('Calculated Magn field x-axis','Calculated Magn field y-axis','Calculated Magn field z-axis');

% Real Magn fields

figure; 
plot(1:size(Rmr1,1),Rmr1(:,1)); hold on
plot(1:size(Rmr1,1),Rmr2(:,1)); hold on
plot(1:size(Rmr1,1),Rmr3(:,1));
xlabel('N°measure along time of process');
legend('Real Magn field x-axis','Real Magn field y-axis','Real Magn field z-axis');


%% Plot Reaction Wheel Torque with Operational Limits
figure;
plot(t, R1, 'r', 'LineWidth', 1.2); hold on;
plot(t, R2, 'g', 'LineWidth', 1.2);
plot(t, R3, 'b', 'LineWidth', 1.2);
yline(torque_limit, 'k--', 'Limit +');
yline(-torque_limit, 'k--', 'Limit -');
legend('RW x', 'RW y', 'RW z', 'Limits', 'Location', 'best');
xlabel('Time [s]');
ylabel('Torque [Nm]');
title('Reaction Wheel Torque vs. Operational Limits');
grid on;
ylim([-1.1*torque_limit 1.1*torque_limit]); 

%% Plot Angular Momentum with Operational Limits
figure;
plot(t, h1, 'r', 'LineWidth', 1.2); hold on;
plot(t, h2, 'g', 'LineWidth', 1.2);
plot(t, h3, 'b', 'LineWidth', 1.2);
yline(h_limit, 'k--', 'Limit +');
yline(-h_limit, 'k--', 'Limit -');
legend('RW x', 'RW y', 'RW z', 'Limits', 'Location', 'best');
xlabel('Time [s]');
ylabel('Angular Momentum [Nms]');
title('RW Angular Momentum vs. Operational Limits');
grid on;
ylim([-1.1*h_limit 1.1*h_limit]); 

%% Plot Wheel Rotational Speed with Operational Limits
figure;
plot(t, omega1, 'r', 'LineWidth', 1.2); hold on;
plot(t, omega2, 'g', 'LineWidth', 1.2);
plot(t, omega3, 'b', 'LineWidth', 1.2);
yline(omega_limit, 'k--', 'Limit +');
yline(-omega_limit, 'k--', 'Limit -');
legend('RW x', 'RW y', 'RW z', 'Limits', 'Location', 'best');
xlabel('Time [s]');
ylabel('Wheel Rotational Speed [rad/s]');
title('RW Rotational Speed vs. Operational Limits');
grid on;
ylim([-1.1*omega_limit 1.1*omega_limit]); 

%% State control %%




% x_dot=Ax+Bu

