%%
clc
clear
close all
%%  GROUP A27
%   LUCA ANZALONE
%   ALESSIO AVOLIO
%   ANTONINO BARBERA
%% GLOBAL CONSTANTS AND VARIABLES DEFINING

mu = 398600.433; % Gravitational parameter   
stepTh = deg2rad(0.1); % True anomaly step size  
r_earth = 6378.388; % Earth radius 
% Note: since plotting all points will result in an almost infinite time of
% transfer due to Matlab approximations,we are plotting some points and not
% all of them;

% ATTENTION:you must wait for the end of the animated plot otherwise the
% orbits will not be plotted correctly;

% Note: the velocity of animation doesn't reflect reality,it depends on 
% the number of updates to frames per second which depends on the function 
% drawnow (see plotOrbit_3D : row 64);

% ATTENTION:in order to run Terra_3D you need to be connected to internet.
%% INITIAL ORBIT CHARACTERIZATION
r_vect_i=[-7659.2540,655.6009,2613.6922]';
v_vect_i=[-2.4790,-6.1260,-2.9260]';

[a_i,e_i,i_i,OM_i,om_i,theta_i]=rv2parorb(r_vect_i,v_vect_i,mu);
parameters_i=[a_i; e_i; i_i; OM_i; om_i; theta_i];
%% FINAL ORBIT CHARACTERIZATION
i_f=1.42;
a_f=11100;
e_f=0.2503;
OM_f=1.6570;
om_f=2.2200;
theta_f=1.7170;

[r_vect_f,v_vect_f]=parorb2rv(a_f,e_f,i_f,OM_f,om_f,theta_f,mu);
parameters_f=[a_f; e_f; i_f; OM_f; om_f; theta_f];
%% INITIAL AND FINAL ORBIT PLOTS
% initial orbit plot:
Terra_3D;
view([150,45]);
plotOrbit_3D(parameters_i,2*pi,stepTh,'no_animation','INITIAL');

% final orbit plot:
Terra_3D
view([150,45]);
plotOrbit_3D(parameters_f,2*pi,stepTh,'no_animation','FINAL');

%% STANDARD STRATEGY: PLANE CHANGE + CHANGE PERIAPSIS ARGUMENT + BITANGENT TRANSFER (Peri->Apo)

% Orbital plane change
[DeltaV_vect,~,~,om_f_PC,th_PC_vect] = changeOrbitalPlane(a_i,e_i,i_i,OM_i,om_i,i_f,OM_f,theta_i,mu);
parameters_cp= [a_i; e_i; i_f; OM_f; om_f_PC; th_PC_vect(2)];

% Periapsis argument change
delta_om = om_f - om_f_PC;
[delta_v_periaps,om_3,theta_f_periapsis,theta_i_periapsis,~,~]=changePeriapsisArg(a_i,e_i,om_f_PC,delta_om);
parameters_periapsis=[a_i; e_i; i_f; OM_f; om_3; theta_f_periapsis(1)];
 
% Bitangent transfer (Peri->Apo)
[delta_v1,delta_v2,delta_t]=bitangentTransfer(a_i,e_i,a_f,e_f,om_3,om_f,"peri->apo");
rp_i=a_i*(1-e_i);
ra_f=a_f*(1+e_f);
parameters_BI=[(rp_i+ra_f)/2;(ra_f-rp_i)/(ra_f+rp_i);i_f;OM_f;om_f;0];
parameters_f_standard=[a_f; e_f; i_f; OM_f; om_f; pi];
% Transfer Cost (DeltaV)
DeltaV_tot=delta_v1+delta_v2+delta_v_periaps+DeltaV_vect(1)

% Transfer time
delta_t_I_PC=timeOfFlight(a_i,e_i,theta_i,th_PC_vect(2));
delta_t_periapsis_change=timeOfFlight(a_i,e_i,th_PC_vect(2),theta_i_periapsis(1));
delta_t_periaps_to_pericenter=timeOfFlight(a_i,e_i,theta_f_periapsis(1),0);
delta_t_f=timeOfFlight(a_f,e_f,pi,theta_f);
Delta_t_TOT=delta_t+delta_t_periaps_to_pericenter+delta_t_periapsis_change+delta_t_I_PC+delta_t_f
Delta_t_TOT_s = seconds(Delta_t_TOT);
Delta_t_TOT_s.Format = 'hh:mm:ss'

% Plots
Terra_3D
% shaded initial and final orbit plots
plotOrbit_3D(parameters_i, 2*pi, stepTh, 'ombra');
plotOrbit_3D(parameters_f, 2*pi, stepTh, 'ombra');
title('Standard Strategy');
    % Initial point -> Change plane point
    plotOrbit_3D(parameters_i, th_PC_vect(2)-theta_i,stepTh,'dinamico','Initial point -> Change plane point');
    % Change plane -> Change periapsis argument
    plotOrbit_3D(parameters_cp, theta_i_periapsis(1)-th_PC_vect(2) ,stepTh,'dinamico','Change plane -> Change periapsis');
    % Change periapsis argument -> Bitangent transfer point
    plotOrbit_3D(parameters_periapsis,0-theta_f_periapsis(1),stepTh,'dinamico','Change periapsis -> Bitangent transfer');
    % Bitangent transfer
    plotOrbit_3D(parameters_BI,pi-0,stepTh,'dinamico','Bitangent transfer');
    % Final orbit
    plotOrbit_3D(parameters_f_standard,theta_f-pi,stepTh,'dinamico','Final orbit');


%% ALTERNATIVE STRATEGY 1 : BIELLIPTIC PLANE CHANGE + CHANGE PERIAPSIS ARGUMENT + Peri->Apo
% from initial point to pericenter -> from pericenter we maneuver to an
% orbit with r_a=25000 km->plane change->return to pericenter of initial
% orbit->from pericenter to change periapsis argument point->bitangent
% transfer from initial pericenter to final apocenter->apocenter to final point

% Bielliptic plane change that minimizes cost
[delta_v_best,r_a_1_best,om_PC,th_PC_vect,a_t,e_t,~]=bielliptic_plane_change(a_i,e_i,i_i,OM_i,om_i,i_f,OM_f,theta_i);
parameters_biel_pc_1= [a_t; e_t; i_i; OM_i; om_i;0];
parameters_biel_pc_2= [a_t; e_t; i_f; OM_f; om_PC;th_PC_vect(1)];

parameters_peri_to_periapsis=[a_i;e_i;i_f;OM_f;om_PC;0];

% Periapsis argument change
delta_om = om_f - om_PC;
[delta_v_periaps,om_3,theta_f_periapsis,theta_i_periapsis,~,~]=changePeriapsisArg(a_i,e_i,om_PC,delta_om);
parameters_periapsis=[a_i; e_i; i_f; OM_f; om_3; theta_f_periapsis(2)];

% Bitangent transfer (Peri->Apo)
[delta_v1,delta_v2,delta_t_bitangent]=bitangentTransfer(a_i,e_i,a_f,e_f,om_3,om_f,"peri->apo");
rp_i=a_i*(1-e_i);
ra_f=a_f*(1+e_f);
parameters_BI=[(rp_i+ra_f)/2;(ra_f-rp_i)/(ra_f+rp_i);i_f;OM_f;om_f;0];
parameters_f_bielliptic=[a_f;e_f;i_f;OM_f;om_f;pi];
% Transfer Cost (DeltaV)
Delta_v_tot_alternative_1=delta_v1+delta_v2+delta_v_periaps+delta_v_best

% Transfer time
delta_t_I_to_pericenter=timeOfFlight(a_i,e_i,theta_i,0);
delta_t_PC_and_return=timeOfFlight(a_t,e_t,0,2*pi);
delta_t_periapsis_change=timeOfFlight(a_i,e_i,0,theta_i_periapsis(2));
delta_t_periaps_to_pericenter=timeOfFlight(a_i,e_i,theta_f_periapsis(2),0);
delta_t_f=timeOfFlight(a_f,e_f,pi,theta_f);
Delta_t_TOT_alternative_1=delta_t_bitangent+delta_t_periaps_to_pericenter+...
    delta_t_periapsis_change+delta_t_I_to_pericenter+delta_t_f+delta_t_PC_and_return
Delta_t_TOT_s_1 = seconds(Delta_t_TOT_alternative_1);
Delta_t_TOT_s_1.Format = 'hh:mm:ss'

% Plots
Terra_3D
plotOrbit_3D(parameters_i, 2*pi, stepTh, 'ombra');
plotOrbit_3D(parameters_f, 2*pi, stepTh, 'ombra');
title('Alternative strategy 1');
    % Initial point -> pericenter
    plotOrbit_3D(parameters_i,0-theta_i,stepTh,'dinamico','Initial point -> Pericenter');
    % pericenter -> bielliptic plane change
    plotOrbit_3D(parameters_biel_pc_1,th_PC_vect(1)-0,stepTh,'dinamico','Pericenter -> bielliptic plane change');
    % Plane Change -> pericenter
    plotOrbit_3D(parameters_biel_pc_2,0-th_PC_vect(1),stepTh,'dinamico','Plane change -> Pericenter');
    % Pericenter -> Change periapsis argument
    plotOrbit_3D(parameters_peri_to_periapsis,theta_i_periapsis(2)-0,stepTh,'dinamico','Pericenter -> Change periapsis');
    % Change periapsis argument -> Bitangent transfer point
    plotOrbit_3D(parameters_periapsis,0-theta_f_periapsis(2),stepTh,'dinamico','Change periapsis -> Bitangent transfer');
    % Bitangent transfer
    plotOrbit_3D(parameters_BI,pi-0,stepTh,'dinamico','Bitangent transfer');
    % Final orbit
    plotOrbit_3D(parameters_f_bielliptic,theta_f-pi,stepTh,'dinamico','Final orbit');
%% ALTERNATIVE STRATEGY 2 : PLANE CHANGE + CHANGE OF PERIAPSIS + BITANGENT TRANSFER : APO->PERI
p_f=a_f*(1-e_f^2);
ra_i=a_i*(1+e_i);

%plane change
[DeltaV_vect,~, ~, om_f_PC, th_PC_vect] = changeOrbitalPlane(a_i,e_i, i_i, OM_i, om_i, i_f, OM_f,theta_i,mu); 
parameters_PC=[a_i;e_i;i_f;OM_f;om_f_PC;th_PC_vect(1)];

% Change periapsis argument
delta_om=om_f-om_f_PC;
[delta_v_periapsis,om_f_PAC,theta_f_PAC,theta_i_PAC,~,~]=changePeriapsisArg(a_i,e_i,om_f_PC,delta_om);
parameters_PAC=[a_i;e_i;i_f;OM_f;om_f_PAC;theta_f_PAC(1)];

% Bitangent transfer from apocenter to final pericenter:Apo->Peri
rp_f=a_f*(1-e_f);
[delta_v1,delta_v2,delta_t_bitangent]=bitangentTransfer(a_i,e_i,a_f,e_f,om_f_PAC,om_f_PAC,"apo->peri");
parameters_BI=[(ra_i+rp_f)/2;(ra_i-rp_f)/(ra_i+rp_f);i_f;OM_f;om_f_PAC;pi];

parameters_to_final_orbit  = [a_f; e_f; i_f; OM_f; om_f;0];

% cost
DeltaV_tot_alternative2=DeltaV_vect(1)+delta_v_periapsis+...
   delta_v1+delta_v2

% Transfer time
delta_t_I_PC=timeOfFlight(a_i,e_i,theta_i,th_PC_vect(1));
delta_t_PC_PAC=timeOfFlight(a_i,e_i,th_PC_vect(1),theta_i_PAC(1));
delta_t_PAC_apocenter=timeOfFlight(a_i,e_i,theta_f_PAC(1),pi);
delta_t_apo_Peri=delta_t_bitangent;
delta_t_final=timeOfFlight(a_f,e_f,0,theta_f);
delta_t_tot_2 =delta_t_I_PC+delta_t_PC_PAC+delta_t_PAC_apocenter+delta_t_apo_Peri+delta_t_final
    delta_t_tot_2_s = seconds(delta_t_tot_2);
    delta_t_tot_2_s.Format = 'hh:mm:ss'

% Plots
Terra_3D
plotOrbit_3D(parameters_i, 2*pi, stepTh, 'ombra');
plotOrbit_3D(parameters_f, 2*pi, stepTh, 'ombra');
title('Alternative strategy 2');
    % Initial point -> Plane change point
    plotOrbit_3D(parameters_i,th_PC_vect(1)-theta_i,stepTh,'dinamico','Initial point -> Plane change point');
    % Plane change -> change periapsis Point
    plotOrbit_3D(parameters_PC, theta_i_PAC(1)-th_PC_vect(1),stepTh,'dinamico','Plane change point -> Change Periapsis point');
    % Change periapsis point -> Tangent maneuver at apocenter
    plotOrbit_3D(parameters_PAC, pi-theta_f_PAC(1),stepTh,'dinamico','Change periapsis point ->  apocenter');
    % apo->peri
    plotOrbit_3D(parameters_BI,0-pi,stepTh, 'dinamico','apocenter -> final pericenter'); 
    % Final orbit
    plotOrbit_3D(parameters_to_final_orbit,theta_f,stepTh,'dinamico','Final');

%% ALTERNATIVE STRATEGY 3 : TANGENT MANEUVER AT PERICENTER + CIRCULARIZATION + DIRECT TRANSFER TO APO2
 % First we go to pericenter -> with a maneuver at pericenter proceed to
 % increase apocenter radius->from peri to new apocenter-> combined maneuver at apocenter 
 % ->direct transfer to final orbit -> transfer to final orbit -> go to final point
 
p_f=a_f*(1-e_f^2);

% tangent maneuver at periapsis
best_delta_v=inf;
theta=(0:0.001:2*pi);
for i=1:1:length(theta)

r_new=p_f/(1+e_f*cos(theta(i)));
[DeltaV_TM, a_TM, e_TM] = tangent_maneuver_periapsis_point(a_i,e_i, r_new, 'apo');
parameters_TM = [a_TM; e_TM; i_i; OM_i; om_i; 0];

% Circularization at Apocenter

[~,~,~, a_CIRC] = circularization(a_TM,e_TM, 'apo');
parameters_CIRC = [a_CIRC; 0; i_i; OM_i; om_i; pi];
parameters_f=[a_f;e_f;i_f;OM_f;om_f;theta_f];

% Secant circular orbit to the apocenter of the final orbit
parameters_f_opt=parameters_f;
parameters_f_opt(6,1)=theta(i);
[parameters_APO,DeltaV_APO,thetaF_APO] = circular_intersection_orbit(a_TM,parameters_CIRC,parameters_f_opt,1);

% Final orbit path
parameters_f_APO = [a_f; e_f; i_f; OM_f; om_f; theta(i)];


% Transfer Cost
DeltaV_TOT = abs(DeltaV_TM) + sum(abs(DeltaV_APO));


% Transfer time 
Delta_t_SP_TM = timeOfFlight(a_i,e_i,theta_i,2*pi);
Delta_t_TM_APO = timeOfFlight(a_TM,e_TM,0,pi);
Delta_t_APO_intersection = timeOfFlight(a_CIRC,0,parameters_APO(6,1),thetaF_APO);
Delta_t_intersection_EP = timeOfFlight(a_f,e_f,parameters_f_APO(6,1),theta_f);

    Delta_t_tot = Delta_t_SP_TM + Delta_t_TM_APO + Delta_t_APO_intersection + Delta_t_intersection_EP;
    
    if(DeltaV_TOT<best_delta_v)
    best_delta_t_vect=[Delta_t_SP_TM,Delta_t_TM_APO,Delta_t_APO_intersection,Delta_t_intersection_EP];
    best_delta_v_vect=[DeltaV_TM;DeltaV_APO];
    best_delta_v=DeltaV_TOT;
    parameters_TM_opt=parameters_TM;
    parameters_APO_opt=parameters_APO; % parameters of the initial point of transfer after change plane
    thetaF_APO_opt=thetaF_APO; % theta between between the first point of intersection
    % and the last one on the circular transfer
    parameters_f_APO_opt=parameters_f_APO; % intersection parameters on the final orbit
    besttheta=theta(i); % best theta of intersection on final orbit
    Delta_t_tot3_best=Delta_t_tot;
    Delta_t_tot3_s_best=seconds(Delta_t_tot3_best);
    Delta_t_tot3_s_best.Format='hh:mm:ss';
    
    end
end

% Transfer Cost
DeltaV_TOT_opt3 = best_delta_v

% Transfer Time
Delta_t_tot3_best
Delta_t_tot3_s_best


Terra_3D
view([70,30]);
xlim([-17500, 15000]); ylim([-17000, 15000]); zlim([-17500, 12500]);
plotOrbit_3D(parameters_i,2*pi,stepTh,'ombra');
plotOrbit_3D(parameters_f,2*pi,stepTh,'ombra');
title('Alternative Strategy 3');
    % Initial point -> Change dimension point
    plotOrbit_3D(parameters_i, 0-theta_i,stepTh,'dinamico','Initial point -> Change dimension point');
    % Change dimension -> Change plane point
    plotOrbit_3D(parameters_TM_opt,pi,stepTh,'dinamico','Change dimension point -> Change Plane point');
    % Change Plane Point -> Intersection
    plotOrbit_3D(parameters_APO_opt,thetaF_APO_opt,stepTh,'dinamico','Change Plane -> Intersection');
    % Intersection -> Final Point
    plotOrbit_3D(parameters_f_APO_opt,theta_f-parameters_f_APO_opt(6),stepTh,'dinamico','Intersection -> Final Point');

