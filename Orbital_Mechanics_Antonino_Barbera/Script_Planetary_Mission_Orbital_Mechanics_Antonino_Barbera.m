%% ========================================================================
%  PLANETARY EXPLORER MISSION – ASSIGNMENT 2 
%  Central body        : Venus
%  Orbit perturbations : J2 + SRP
%  Repeating GT ratio  : k = 42, m = 1
% ========================================================================

clc; clear; close all;
tic;

%% ========================================================================
% 1) CONSTANTS + NOMINAL ORBIT
% ========================================================================
muV     = astroConstants(12);        % [km^3/s^2]
RV      = astroConstants(22);        % [km]
J2V     = astroConstants(32);        % [-]
TsidV_h = astroConstants(52);        % [h] (Venus retrograde -> negative expected)
solirrV = astroConstants(72);        % [W/m^2]

% Venus rotation rate (deg/s, negative for retrograde)
we_deg = 360/(TsidV_h*3600);
we     = deg2rad(we_deg);

% Nominal Keplerian orbit (angles in rad)
a   = 24.558e4;                      % [km]
e   = 0.2043;                        % [-]
i   = deg2rad(127);                  % [rad]
OM  = deg2rad(140);                  % [rad]
om  = deg2rad(131);                  % [rad]
f0  = 0;                             % [rad]  (given: initial true anomaly always 0)

% Epoch
date0   = [2041, 7, 10, 15, 47, 45];
t0_mjd  = date2mjd2000(date0);
t0      = t0_mjd*86400;              % [s]
% NB: ODEs use absolute time t [s] from MJD2000 (to call uplanet consistently).
% Ground-track longitude uses relative time (t - t0) to avoid arbitrary offsets.


% Nominal orbital period
T   = 2*pi*sqrt(a^3/muV);            % [s]

% SRP parameters 
% simplified SRP model (cannonball, no eclipses, simplified geometry) -> may yield net energy injection over long spans.
cR       = 1.0;
AMratio  = 1.1509;                   % [m^2/kg]

% Repeating GT ratio
k = 42; m = 1;

fprintf('\n=== VENUS INPUT ===\n');
fprintf('muV     = %.6e km^3/s^2\n', muV);
fprintf('RV      = %.3f km\n', RV);
fprintf('J2V     = %.6e\n', J2V);
fprintf('TsidV_h = %.6f h\n', TsidV_h);
fprintf('we_deg  = %.6e deg/s (negative expected)\n', we_deg);
fprintf('T_orb   = %.3f h\n', T/3600);

%% ========================================================================
% Plot settings (background + readability)
% ========================================================================
venusTexFile = 'VenusTexture.jpg';   % put in same folder as this script

thetaG0 = 0;                         % [deg]
% Assumption: thetaG0 = theta_G(t0) set to 0 deg.
% This does NOT affect repeatability properties, only the absolute longitude offset.

% Sampling (smooth GT without wasting CPU)
Npts1  = 4000;
Npts10 = 12000;
Npts30 = 12000;

%% ========================================================================
% 2) NOMINAL GROUND TRACK (2BP)
% ========================================================================
kep0 = [a, e, i, OM, om, f0];
y0   = kep2car(kep0, muV);

tspan_1orb  = linspace(0, 1*T,        Npts1);
tspan_10orb = linspace(0,10*T,        Npts10);
tspan_30day = linspace(0,30*24*3600,  Npts30);

[~,~, lon_1,  lat_1 ] = ground_track_venus(y0, thetaG0, tspan_1orb,  muV, we_deg);
[~,~, lon_10, lat_10] = ground_track_venus(y0, thetaG0, tspan_10orb, muV, we_deg);
[~,~, lon_30, lat_30] = ground_track_venus(y0, thetaG0, tspan_30day, muV, we_deg);

% Fix wrap artifacts (break line at +/-180 jumps)
[lon_1p,  lat_1p ] = gt_break_wrap(lon_1,  lat_1,  180);
[lon_10p, lat_10p] = gt_break_wrap(lon_10, lat_10, 180);
[lon_30p, lat_30p] = gt_break_wrap(lon_30, lat_30, 180);

figure('Name','GT Nominal 2BP - 1 orbit');
plot_gt_map_venus(venusTexFile);
hold on;
plot(lon_1p, lat_1p, 'LineWidth', 1.2);
plot(lon_1(1),lat_1(1),'o','LineWidth',1.4,'MarkerSize',6);
plot(lon_1(end),lat_1(end),'s','LineWidth',1.4,'MarkerSize',6);
title('Nominal ground track (2BP) - 1 orbit');
legend({'Ground track','Start','End'},'Location','northoutside','NumColumns',3);

figure('Name','GT Nominal 2BP - 10 orbits');
plot_gt_map_venus(venusTexFile);
hold on;
plot(lon_10p, lat_10p, 'LineWidth', 1.1);
title('Nominal ground track (2BP) - 10 orbits');
legend({'Ground track'},'Location','northoutside');

figure('Name','GT Nominal 2BP - ~30 days');
plot_gt_map_venus(venusTexFile);
hold on;
plot(lon_30p, lat_30p, 'LineWidth', 1.1);
title('Nominal ground track (2BP) - ~30 days');
legend({'Ground track'},'Location','northoutside');

%% ========================================================================
% 3) REPEATING GROUND TRACK (2BP)
% ========================================================================
% Repeating GT:
% only the magnitude of the planet rotation rate matters for commensurability;
% the sign (retrograde/prograde) only flips the GT direction.
% abs(we) is handled inside arepeatingGT().
a_repGT = arepeatingGT(k, m, muV, we);
T_rep   = 2*pi*sqrt(a_repGT^3/muV);

fprintf('\n=== REPEATING GT (2BP) ===\n');
fprintf('a_nom = %.3f km\n', a);
fprintf('a_rep = %.3f km\n', a_repGT);
fprintf('Delta a = %.3f km\n', a_repGT - a);
fprintf('T_rep   = %.3f h\n', T_rep/3600);
fprintf('m*Tsid  = %.3f h\n', (m*abs(TsidV_h)));

kep_rep0 = [a_repGT, e, i, OM, om, f0];
y0_rep   = kep2car(kep_rep0, muV);

tspan_rep_10orb = linspace(0,10*T_rep, Npts10);
[~,~, lon_rep_10, lat_rep_10] = ground_track_venus(y0_rep, thetaG0, tspan_rep_10orb, muV, we_deg);
[lon_rep_10p, lat_rep_10p] = gt_break_wrap(lon_rep_10, lat_rep_10, 180);

figure('Name','Nominal vs Repeating GT (2BP)');
plot_gt_map_venus(venusTexFile);
hold on;
plot(lon_10p,     lat_10p,     'LineWidth', 1.0);
plot(lon_rep_10p, lat_rep_10p, 'LineWidth', 1.2);
title('Nominal vs Repeating ground track (2BP)');
legend({'Nominal (2BP)','Repeating (2BP)'},'Location','northoutside','NumColumns',2);

% Repeatability check over k orbits (wrap-aware)
tspan_rep_check = linspace(0, k*T_rep, 20000);
[~,~, lon_rep_chk, lat_rep_chk] = ground_track_venus(y0_rep, thetaG0, tspan_rep_check, muV, we_deg);

d_lon = wrapTo180(lon_rep_chk(end) - lon_rep_chk(1));
d_lat = lat_rep_chk(end) - lat_rep_chk(1);
fprintf('Repeatability check over %d orbits: dLon=%.6e deg, dLat=%.6e deg\n', k, d_lon, d_lat);

% Visual closure over one full repeating cycle (k orbits)
tspan_rep_k = linspace(0, k*T_rep, 40000);
[~,~, lon_rep_k, lat_rep_k] = ground_track_venus(y0_rep, thetaG0, tspan_rep_k, muV, we_deg);
[lon_rep_kp, lat_rep_kp] = gt_break_wrap(lon_rep_k, lat_rep_k, 180);

figure('Name',sprintf('Repeating GT (2BP) - %d orbits (closure)',k));
plot_gt_map_venus(venusTexFile); hold on;
plot(lon_rep_kp, lat_rep_kp, 'LineWidth', 1.1);
plot(lon_rep_k(1),  lat_rep_k(1),  'o','Color','r','LineWidth',1.2,'MarkerSize',6);
plot(lon_rep_k(end),lat_rep_k(end),'s','Color','g','LineWidth',1.2,'MarkerSize',6);
title(sprintf('Repeating ground track (2BP) - %d orbits (closure)',k));
legend({'Ground track','Start','End'},'Location','northoutside','NumColumns',3);

%% ========================================================================
% 4) GROUND TRACK WITH PERTURBATIONS (J2 + SRP)
% ========================================================================
Norb_GT = 10;
tspan_GT_nom = linspace(t0, t0 + Norb_GT*T,     5000);
tspan_GT_rep = linspace(t0, t0 + Norb_GT*T_rep, 5000);

% Tolerances: stricter for GT geometry to avoid longitude drift
optsGT = odeset('RelTol',1e-10,'AbsTol',1e-12);

[TT_GT_nom, Y_GT_nom] = ode113(@(t,y) ...
    odeCartVenus_J2_SRP(t,y,muV,J2V,RV,cR,AMratio,solirrV), ...
    tspan_GT_nom, y0, optsGT);

lon_per_nom = zeros(numel(TT_GT_nom),1);
lat_per_nom = zeros(numel(TT_GT_nom),1);
for j = 1:numel(TT_GT_nom)
    rj = Y_GT_nom(j,1:3);
    alpha = wrapTo360(atan2d(rj(2), rj(1)));
    delta = asind(rj(3)/norm(rj));
    dtj = TT_GT_nom(j) - TT_GT_nom(1);  % NB: use dt relative to first sample for theta_G to avoid implicit dependence on t0
    lon_per_nom(j) = wrapTo180(alpha - (thetaG0 + we_deg*dtj));
    lat_per_nom(j) = delta;
end

[TT_GT_rep, Y_GT_rep] = ode113(@(t,y) ...
    odeCartVenus_J2_SRP(t,y,muV,J2V,RV,cR,AMratio,solirrV), ...
    tspan_GT_rep, y0_rep, optsGT);

lon_per_rep = zeros(numel(TT_GT_rep),1);
lat_per_rep = zeros(numel(TT_GT_rep),1);
for j = 1:numel(TT_GT_rep)
    rj = Y_GT_rep(j,1:3);
    alpha = wrapTo360(atan2d(rj(2), rj(1)));
    delta = asind(rj(3)/norm(rj));
    dtj = TT_GT_rep(j) - TT_GT_rep(1);  % robust (no implicit t0)
    lon_per_rep(j) = wrapTo180(alpha - (thetaG0 + we_deg*dtj));
    lat_per_rep(j) = delta;
end

% Break wrap for perturbed GT too
[lon_per_nomp, lat_per_nomp] = gt_break_wrap(lon_per_nom, lat_per_nom, 180);
[lon_per_repp, lat_per_repp] = gt_break_wrap(lon_per_rep, lat_per_rep, 180);

figure('Name','Nominal GT: 2BP vs J2+SRP');
plot_gt_map_venus(venusTexFile);
hold on;
plot(lon_10p,        lat_10p,        'LineWidth',1.0);
plot(lon_per_nomp,   lat_per_nomp,   'LineWidth',1.0);
title('Nominal GT: 2BP vs J2+SRP');
legend({'2BP (nominal a)','J2+SRP (Cartesian)'},'Location','northoutside','NumColumns',2);

figure('Name','Repeating GT: 2BP vs J2+SRP');
plot_gt_map_venus(venusTexFile);
hold on;
plot(lon_rep_10p,    lat_rep_10p,    'LineWidth',1.0);
plot(lon_per_repp,   lat_per_repp,   'LineWidth',1.0);
title('Repeating GT (2BP) vs with J2+SRP');
legend({'Repeating (2BP)','Same a_{rep} + J2+SRP'},'Location','northoutside','NumColumns',2);

%% ========================================================================
% 5) PROPAGATION COMPARISON: GAUSS vs CARTESIAN (J2 only)
% ========================================================================
% Short-span (10 orbits): compare Gauss vs Cartesian with tight tolerances
% while limiting accumulated numerical errors and runtime.
kprop = 10;
Nprop = 1500;
tspanP = linspace(t0, t0 + kprop*T, Nprop);

% Tolerances: slightly looser than GT, suitable for element comparison
optsP  = odeset('RelTol',1e-9,'AbsTol',1e-11);

fprintf('\n=== PROPAGATION (J2 only) ===\n');

tic;
[TP_gauss_J2, kep_gauss_J2] = ode113(@(t,kep) ...
    odeGaussVenus_J2(t, kep, muV, J2V, RV), ...
    tspanP, kep0(:), optsP);
t_gauss = toc;

tic;
[TP_cart_J2, y_cart_J2] = ode113(@(t,y) ...
    odeCartVenus_J2(t, y, muV, J2V, RV), ...
    tspanP, y0, optsP);
t_cart = toc;

% Cartesian -> Kepler using YOUR car2kep (deg output)
N = numel(TP_cart_J2);
kep_cart_J2 = zeros(N,6);
for kidx = 1:N
    yk = y_cart_J2(kidx,:)';
    kep_deg = car2kep(yk, muV);           % [a e i OM om theta] angles in deg
    kep_cart_J2(kidx,1) = kep_deg(1);
    kep_cart_J2(kidx,2) = kep_deg(2);
    kep_cart_J2(kidx,3:6) = deg2rad(kep_deg(3:6)); % to rad
end

% Unwrap OM, om only (f not unwrapped)
kep_gauss_J2(:,4:5) = unwrap(kep_gauss_J2(:,4:5));
kep_cart_J2(:,4:5)  = unwrap(kep_cart_J2(:,4:5));

tau = (TP_cart_J2 - t0)/T;

figure('Name','Gauss vs Cartesian (J2)');
tiledlayout(2,3,'Padding','compact','TileSpacing','compact');

nexttile; grid on; hold on;
plot(tau,kep_cart_J2(:,1),'LineWidth',1.0);
plot(tau,kep_gauss_J2(:,1),'--','LineWidth',1.0);
title('a (J2)'); xlabel('Time [#orbits]'); ylabel('a [km]');

nexttile; grid on; hold on;
plot(tau,kep_cart_J2(:,2),'LineWidth',1.0);
plot(tau,kep_gauss_J2(:,2),'--','LineWidth',1.0);
title('e (J2)'); xlabel('Time [#orbits]'); ylabel('e [-]');

nexttile; grid on; hold on;
plot(tau,rad2deg(kep_cart_J2(:,3)),'LineWidth',1.0);
plot(tau,rad2deg(kep_gauss_J2(:,3)),'--','LineWidth',1.0);
title('i (J2)'); xlabel('Time [#orbits]'); ylabel('i [deg]');

nexttile; grid on; hold on;
plot(tau,rad2deg(kep_cart_J2(:,4)),'LineWidth',1.0);
plot(tau,rad2deg(kep_gauss_J2(:,4)),'--','LineWidth',1.0);
title('\Omega (J2)'); xlabel('Time [#orbits]'); ylabel('\Omega [deg]');

nexttile; grid on; hold on;
plot(tau,rad2deg(kep_cart_J2(:,5)),'LineWidth',1.0);
plot(tau,rad2deg(kep_gauss_J2(:,5)),'--','LineWidth',1.0);
title('\omega (J2)'); xlabel('Time [#orbits]'); ylabel('\omega [deg]');

nexttile; grid on; hold on;
plot(tau,mod(rad2deg(kep_cart_J2(:,6)),360),'LineWidth',1.0);
plot(tau,mod(rad2deg(kep_gauss_J2(:,6)),360),'--','LineWidth',1.0);
title('f (J2)'); xlabel('Time [#orbits]'); ylabel('f [deg]');
legend({'Cartesian','Gauss'},'Location','best');

% Errors (wrap-aware for angular diffs)
err_a  = abs(kep_cart_J2(:,1) - kep_gauss_J2(:,1))./abs(kep_cart_J2(:,1)); % rel to Cartesian
err_e  = abs(kep_cart_J2(:,2) - kep_gauss_J2(:,2));
err_i  = abs(rad2deg(kep_cart_J2(:,3) - kep_gauss_J2(:,3)));
err_OM = abs(rad2deg(wrapToPi(kep_cart_J2(:,4) - kep_gauss_J2(:,4))));
err_om = abs(rad2deg(wrapToPi(kep_cart_J2(:,5) - kep_gauss_J2(:,5))));
err_f  = abs(rad2deg(wrapToPi(kep_cart_J2(:,6) - kep_gauss_J2(:,6))));

figure('Name','Errors: Gauss vs Cartesian (J2)');
tiledlayout(2,3,'Padding','compact','TileSpacing','compact');

nexttile; semilogy(tau,err_a,'LineWidth',1.0);  grid on; title('rel err a');  xlabel('Time [#orbits]');
nexttile; semilogy(tau,err_e,'LineWidth',1.0);  grid on; title('abs err e');  xlabel('Time [#orbits]');
nexttile; semilogy(tau,err_i,'LineWidth',1.0);  grid on; title('err i [deg]');xlabel('Time [#orbits]');
nexttile; semilogy(tau,err_OM,'LineWidth',1.0); grid on; title('err \Omega [deg]');xlabel('Time [#orbits]');
nexttile; semilogy(tau,err_om,'LineWidth',1.0); grid on; title('err \omega [deg]');xlabel('Time [#orbits]');
nexttile; semilogy(tau,err_f,'LineWidth',1.0);  grid on; title('err f [deg]');xlabel('Time [#orbits]');

fprintf('CPU time Gauss (J2): %.3f s\n', t_gauss);
fprintf('CPU time Cart  (J2): %.3f s\n', t_cart);

%% ========================================================================
% 5bis) PROPAGATION COMPARISON: GAUSS vs CARTESIAN (J2 + SRP)
% ========================================================================
fprintf('\n=== PROPAGATION (J2 + SRP) ===\n');

tic;
[TP_gauss_JSRP, kep_gauss_JSRP] = ode113(@(t,kep) ...
    odeGaussVenus_J2_SRP(t, kep, muV, J2V, RV, cR, AMratio, solirrV), ...
    tspanP, kep0(:), optsP);
t_gauss2 = toc;

tic;
[TP_cart_JSRP, y_cart_JSRP_cmp] = ode113(@(t,y) ...
    odeCartVenus_J2_SRP(t,y,muV,J2V,RV,cR,AMratio,solirrV), ...
    tspanP, y0, optsP);
t_cart2 = toc;

N2 = numel(TP_cart_JSRP);
kep_cart_JSRP = zeros(N2,6);
for kidx = 1:N2
    yk = y_cart_JSRP_cmp(kidx,:)';
    kep_deg = car2kep(yk, muV);
    kep_cart_JSRP(kidx,1) = kep_deg(1);
    kep_cart_JSRP(kidx,2) = kep_deg(2);
    kep_cart_JSRP(kidx,3:6) = deg2rad(kep_deg(3:6));
end

kep_gauss_JSRP(:,4:5) = unwrap(kep_gauss_JSRP(:,4:5));
kep_cart_JSRP(:,4:5)  = unwrap(kep_cart_JSRP(:,4:5));

tau2 = (TP_cart_JSRP - t0)/T;

figure('Name','Gauss vs Cartesian (J2+SRP)');
tiledlayout(2,3,'Padding','compact','TileSpacing','compact');

nexttile; grid on; hold on;
plot(tau2,kep_cart_JSRP(:,1),'LineWidth',1.0);
plot(tau2,kep_gauss_JSRP(:,1),'--','LineWidth',1.0);
title('a (J2+SRP)'); xlabel('Time [#orbits]'); ylabel('a [km]');

nexttile; grid on; hold on;
plot(tau2,kep_cart_JSRP(:,2),'LineWidth',1.0);
plot(tau2,kep_gauss_JSRP(:,2),'--','LineWidth',1.0);
title('e (J2+SRP)'); xlabel('Time [#orbits]'); ylabel('e [-]');

nexttile; grid on; hold on;
plot(tau2,rad2deg(kep_cart_JSRP(:,3)),'LineWidth',1.0);
plot(tau2,rad2deg(kep_gauss_JSRP(:,3)),'--','LineWidth',1.0);
title('i (J2+SRP)'); xlabel('Time [#orbits]'); ylabel('i [deg]');

nexttile; grid on; hold on;
plot(tau2,rad2deg(kep_cart_JSRP(:,4)),'LineWidth',1.0);
plot(tau2,rad2deg(kep_gauss_JSRP(:,4)),'--','LineWidth',1.0);
title('\Omega (J2+SRP)'); xlabel('Time [#orbits]'); ylabel('\Omega [deg]');

nexttile; grid on; hold on;
plot(tau2,rad2deg(kep_cart_JSRP(:,5)),'LineWidth',1.0);
plot(tau2,rad2deg(kep_gauss_JSRP(:,5)),'--','LineWidth',1.0);
title('\omega (J2+SRP)'); xlabel('Time [#orbits]'); ylabel('\omega [deg]');

nexttile; grid on; hold on;
plot(tau2,mod(rad2deg(kep_cart_JSRP(:,6)),360),'LineWidth',1.0);
plot(tau2,mod(rad2deg(kep_gauss_JSRP(:,6)),360),'--','LineWidth',1.0);
title('f (J2+SRP)'); xlabel('Time [#orbits]'); ylabel('f [deg]');
legend({'Cartesian','Gauss'},'Location','best');

fprintf('CPU time Gauss (J2+SRP): %.3f s\n', t_gauss2);
fprintf('CPU time Cart  (J2+SRP): %.3f s\n', t_cart2);

%% ========================================================================
% 6) ORBIT PROPAGATION (J2 + SRP, CARTESIAN ONLY) – LONGER SPAN
% ========================================================================
fprintf('\n========== ORBIT PROPAGATION (J2 + SRP, Cartesian, long) ==========\n');

% Long-span (50 orbits): reveal long-period/secular effects of SRP + J2
% beyond orbit-scale oscillations (used later for filtering).
kprop_JSRP  = 50;
Nprop_JSRP  = 5000;
tspan_JSRP  = linspace(t0, t0 + kprop_JSRP*T, Nprop_JSRP);
opts_ode_JSRP = odeset('RelTol',1e-9,'AbsTol',1e-11);

tic_cart_JSRP = tic;
[TP_cart_JSRP, y_cart_JSRP] = ode113(@(t,y) ...
    odeCartVenus_J2_SRP(t, y, muV, J2V, RV, cR, AMratio, solirrV), ...
    tspan_JSRP, y0, opts_ode_JSRP);
t_cart_JSRP = toc(tic_cart_JSRP);
fprintf('CPU time (Cartesian, J2+SRP, long) : %.2f s\n', t_cart_JSRP);

N_JSRP = size(y_cart_JSRP,1);
kep_cart_JSRP_long = zeros(N_JSRP,6);
for k_idx = 1:N_JSRP
    yk = y_cart_JSRP(k_idx,:)';
    kep_deg = car2kep(yk, muV);
    kep_cart_JSRP_long(k_idx,1) = kep_deg(1);
    kep_cart_JSRP_long(k_idx,2) = kep_deg(2);
    kep_cart_JSRP_long(k_idx,3:6) = deg2rad(kep_deg(3:6));
end

tau_cart_JSRP_long = (TP_cart_JSRP - t0)/T;

%% ========================================================================
% 7) LONG-TERM EVOLUTION + LOW-PASS FILTERING (J2 + SRP)
% ========================================================================
fprintf('\n=========== LONG-TERM EVOLUTION + LOW-PASS FILTERING (J2 + SRP) =========\n');

% Time vector and Keplerian elements (from Cartesian propagation)
T_long_vec = TP_cart_JSRP;
kep_long   = kep_cart_JSRP_long;

% Time expressed in number of orbital periods
tau_long = (T_long_vec - t0)/T;

% Average integration step
dt_avg = mean(diff(T_long_vec));

% Low-pass filter windows (based on orbital period)
nwin_1T = max(1, round(T/dt_avg));        % 1 orbital period
nwin_5T = max(1, round(5*T/dt_avg));      % 5 orbital periods

% Apply moving-average low-pass filters
kep_filt_1T = movmean(kep_long, nwin_1T, 1);
kep_filt_5T = movmean(kep_long, nwin_5T, 1);

% Unwrap angular elements (Ω, ω) for plotting clarity
kep_plot = kep_long;
kep_plot(:,4:5)    = unwrap(kep_plot(:,4:5));
kep_filt_1T(:,4:5) = unwrap(kep_filt_1T(:,4:5));
kep_filt_5T(:,4:5) = unwrap(kep_filt_5T(:,4:5));

% --- Color palette
colOsc = [0.00 0.45 0.74];   % blue
col1T  = [0.47 0.67 0.19];   % green
col5T  = [0.85 0.33 0.10];   % orange

fig = figure('Name','Long-term element evolution (J2+SRP)','Color','w');
set(fig,'Position',[100 100 1100 650]);

tl = tiledlayout(fig,3,2,'Padding','compact','TileSpacing','compact');

% NOTE: SRP model is simplified (no eclipses, simplified geometry) -> may yield net energy injection.

% --- a
ax1 = nexttile; grid(ax1,'on'); hold(ax1,'on');
hOsc = plot(ax1,tau_long, kep_plot(:,1),    'LineWidth',0.8,'Color',colOsc);
h1T  = plot(ax1,tau_long, kep_filt_1T(:,1), 'LineWidth',1.0,'Color',col1T);
h5T  = plot(ax1,tau_long, kep_filt_5T(:,1), 'LineWidth',1.2,'Color',col5T);
xlabel(ax1,'Time [#orbits]'); ylabel(ax1,'a [km]'); title(ax1,'Semi-major axis');

% --- e
ax2 = nexttile; grid(ax2,'on'); hold(ax2,'on');
plot(ax2,tau_long, kep_plot(:,2),     'LineWidth',0.8,'Color',colOsc);
plot(ax2,tau_long, kep_filt_1T(:,2),  'LineWidth',1.0,'Color',col1T);
plot(ax2,tau_long, kep_filt_5T(:,2),  'LineWidth',1.2,'Color',col5T);
xlabel(ax2,'Time [#orbits]'); ylabel(ax2,'e [-]'); title(ax2,'Eccentricity');

% --- i
ax3 = nexttile; grid(ax3,'on'); hold(ax3,'on');
plot(ax3,tau_long, rad2deg(kep_plot(:,3)),     'LineWidth',0.8,'Color',colOsc);
plot(ax3,tau_long, rad2deg(kep_filt_1T(:,3)),  'LineWidth',1.0,'Color',col1T);
plot(ax3,tau_long, rad2deg(kep_filt_5T(:,3)),  'LineWidth',1.2,'Color',col5T);
xlabel(ax3,'Time [#orbits]'); ylabel(ax3,'i [deg]'); title(ax3,'Inclination');

% --- RAAN
ax4 = nexttile; grid(ax4,'on'); hold(ax4,'on');
plot(ax4,tau_long, rad2deg(kep_plot(:,4)),     'LineWidth',0.8,'Color',colOsc);
plot(ax4,tau_long, rad2deg(kep_filt_1T(:,4)),  'LineWidth',1.0,'Color',col1T);
plot(ax4,tau_long, rad2deg(kep_filt_5T(:,4)),  'LineWidth',1.2,'Color',col5T);
xlabel(ax4,'Time [#orbits]'); ylabel(ax4,'\Omega [deg]'); title(ax4,'RAAN');

% --- omega
ax5 = nexttile; grid(ax5,'on'); hold(ax5,'on');
plot(ax5,tau_long, rad2deg(kep_plot(:,5)),     'LineWidth',0.8,'Color',colOsc);
plot(ax5,tau_long, rad2deg(kep_filt_1T(:,5)),  'LineWidth',1.0,'Color',col1T);
plot(ax5,tau_long, rad2deg(kep_filt_5T(:,5)),  'LineWidth',1.2,'Color',col5T);
xlabel(ax5,'Time [#orbits]'); ylabel(ax5,'\omega [deg]'); title(ax5,'Argument of pericenter');

% --- note
ax6 = nexttile; axis(ax6,'off');
text(ax6,0.02,0.75, ...
    {'Note: true anomaly f is not shown.', ...
     'Dominated by orbital phase and wrapping; not meaningful here.'}, ...
    'FontSize',10);

% --- Global legend
lgd = legend(ax1,[hOsc h1T h5T],{'Osculating','LPF (1T)','LPF (5T)'});
lgd.Box = 'off';
lgd.Orientation = 'horizontal';
lgd.Units = 'normalized';
lgd.Position = [0.33 0.965 0.34 0.03];



%% ========================================================================
% 8) 3D ORBIT GEOMETRY (J2 + SRP)
% ========================================================================
fprintf('\n================ ORBIT GEOMETRY (J2 + SRP) ============\n');

r_JSRP  = y_cart_JSRP(:,1:3);
r_norm  = vecnorm(r_JSRP,2,2);
tau_JSRP = (TP_cart_JSRP - t0)/T;

mask_1orb = tau_JSRP <= 1;
r_1orb = r_JSRP(mask_1orb,:);


fig = figure('Name','3D geometry (J2+SRP)','Color','w');
set(fig,'Position',[100 100 1100 520]);

tl = tiledlayout(fig,1,2,'Padding','compact','TileSpacing','compact');

% ------------------------------------------------------------------------
% Tile 1: 3D orbit + planet
% ------------------------------------------------------------------------
ax1 = nexttile(tl,1);

% --- Planet (Venus) ---
Np = 60;
[Xp,Yp,Zp] = sphere(Np);
surf(ax1, RV*Xp, RV*Yp, RV*Zp, ...
    'FaceColor',[0.85 0.6 0.4], ...
    'EdgeColor','none', ...
    'FaceAlpha',0.25);
hold(ax1,'on');

% --- Orbit (first orbit only) ---
h_orb = plot3(ax1, r_1orb(:,1), r_1orb(:,2), r_1orb(:,3), ...
    'LineWidth',1.2);

h_start = plot3(ax1, r_1orb(1,1), r_1orb(1,2), r_1orb(1,3), ...
    'o','LineWidth',1.2,'MarkerSize',6);

h_end = plot3(ax1, r_1orb(end,1), r_1orb(end,2), r_1orb(end,3), ...
    's','LineWidth',1.2,'MarkerSize',6);

grid(ax1,'on'); box(ax1,'on');
axis(ax1,'equal');
xlabel(ax1,'x [km]');
ylabel(ax1,'y [km]');
zlabel(ax1,'z [km]');
view(ax1,35,25);

% no title on the axes
title(ax1,'');

% Legend attached ONLY to the 3D axes
lgd = legend(ax1,[h_orb h_start h_end],{'Orbit','Start','End'}, ...
    'Orientation','horizontal');
lgd.Box = 'off';
lgd.Units = 'normalized';
lgd.Position = [0.16 0.92 0.30 0.05];

% ------------------------------------------------------------------------
% Tile 2: radius evolution
% ------------------------------------------------------------------------
ax2 = nexttile(tl,2);
plot(ax2, tau_JSRP, r_norm/1e5,'LineWidth',1.2);
grid(ax2,'on'); box(ax2,'on');
xlabel(ax2,'Time [#orbits]');
ylabel(ax2,'r [10^5 km]');
title(ax2,'Radius evolution (J2 + SRP)');

% Global Title
title(tl,'First nominal orbit (J2 + SRP)','FontWeight','bold');





%% ========================================================================
% 9) REAL DATA ANALYSIS (EARTH SATELLITES – TLE)
%     ENVISAT (LEO) vs EWS-G1 (GEO/GSO)  -- TLE-derived elements from
%     spacetrak
% ========================================================================
fprintf('\n================ REAL DATA ANALYSIS (EARTH) ============\n');

% --- Read TLE series (Keplerian elements directly from TLE, no propagation)
[t_LEO, a_LEO, e_LEO, i_LEO, OM_LEO, om_LEO, M_LEO] = read_tle_series('tle_ENVISAT_LEO.txt');
[t_GEO, a_GEO, e_GEO, i_GEO, OM_GEO, om_GEO, M_GEO] = read_tle_series('tle_EWS-G1_GEOG.txt');

% --- Sort by epoch (Space-Track exports are not always ordered)
[t_LEO, idx] = sort(t_LEO);
a_LEO=a_LEO(idx); e_LEO=e_LEO(idx); i_LEO=i_LEO(idx); OM_LEO=OM_LEO(idx); om_LEO=om_LEO(idx); M_LEO=M_LEO(idx);

[t_GEO, idx] = sort(t_GEO);
a_GEO=a_GEO(idx); e_GEO=e_GEO(idx); i_GEO=i_GEO(idx); OM_GEO=OM_GEO(idx); om_GEO=om_GEO(idx); M_GEO=M_GEO(idx);

% --- Remove duplicate epochs (keep last occurrence)
%     (duplicates exist in your snippets, e.g., EWS has same epoch repeated)
[t_LEO_u, ia] = unique(t_LEO, 'last');
a_LEO=a_LEO(ia); e_LEO=e_LEO(ia); i_LEO=i_LEO(ia); OM_LEO=OM_LEO(ia); om_LEO=om_LEO(ia); M_LEO=M_LEO(ia);
t_LEO=t_LEO_u;

[t_GEO_u, ia] = unique(t_GEO, 'last');
a_GEO=a_GEO(ia); e_GEO=e_GEO(ia); i_GEO=i_GEO(ia); OM_GEO=OM_GEO(ia); om_GEO=om_GEO(ia); M_GEO=M_GEO(ia);
t_GEO=t_GEO_u;

% --- Sanity check: strictly increasing
if any(diff(t_LEO) <= 0) || any(diff(t_GEO) <= 0)
    warning('Real data analysis: non-increasing epochs detected after cleaning (check TLE parsing).');
end

% --- Choose a meaningful observation arc (per satellite)
Ndays = 360;   

% ENVISAT: keep last Ndays available in file
t_end = t_LEO(end);
mask = (t_LEO >= t_end - Ndays);
t_LEO = t_LEO(mask); a_LEO=a_LEO(mask); e_LEO=e_LEO(mask);
i_LEO=i_LEO(mask); OM_LEO=OM_LEO(mask); om_LEO=om_LEO(mask); M_LEO=M_LEO(mask);

% EWS-G1: keep last Ndays available in file
t_end = t_GEO(end);
mask = (t_GEO >= t_end - Ndays);
t_GEO = t_GEO(mask); a_GEO=a_GEO(mask); e_GEO=e_GEO(mask);
i_GEO=i_GEO(mask); OM_GEO=OM_GEO(mask); om_GEO=om_GEO(mask); M_GEO=M_GEO(mask);

% --- Build relative time axes (each series starts at 0)
t_LEO_rel = t_LEO - t_LEO(1);
t_GEO_rel = t_GEO - t_GEO(1);

fig = figure('Name','Real data analysis: ENVISAT (LEO) vs EWS-G1 (GEO/GSO) (TLE-based)', ...
             'Color','w');
set(fig,'Position',[100 100 1100 650]);

tl = tiledlayout(fig,3,2,'Padding','compact','TileSpacing','compact');

% create space above tiles for the global legend
tl.OuterPosition = [0 0 1 0.94];

% Consistent colors
colLEO = [0.00 0.45 0.74];   % blue
colGEO = [0.85 0.33 0.10];   % orange

% ------------------------------------------------------------------------
% Semi-major axis
ax1 = nexttile(tl,1); grid(ax1,'on'); hold(ax1,'on');
hLEO = plot(ax1,t_LEO_rel, a_LEO, 'LineWidth',1.2,'Color',colLEO);
hGEO = plot(ax1,t_GEO_rel, a_GEO, 'LineWidth',1.2,'Color',colGEO);
xlabel(ax1,'Time [days]');
ylabel(ax1,'a [km]');
title(ax1,'Semi-major axis (TLE-derived)');

% ------------------------------------------------------------------------
% Eccentricity
ax2 = nexttile(tl,2); grid(ax2,'on'); hold(ax2,'on');
plot(ax2,t_LEO_rel, e_LEO, 'LineWidth',1.2,'Color',colLEO);
plot(ax2,t_GEO_rel, e_GEO, 'LineWidth',1.2,'Color',colGEO);
xlabel(ax2,'Time [days]');
ylabel(ax2,'e [-]');
title(ax2,'Eccentricity (TLE-derived)');

% ------------------------------------------------------------------------
% Inclination
ax3 = nexttile(tl,3); grid(ax3,'on'); hold(ax3,'on');
plot(ax3,t_LEO_rel, rad2deg(i_LEO), 'LineWidth',1.2,'Color',colLEO);
plot(ax3,t_GEO_rel, rad2deg(i_GEO), 'LineWidth',1.2,'Color',colGEO);
xlabel(ax3,'Time [days]');
ylabel(ax3,'i [deg]');
title(ax3,'Inclination (TLE-derived)');

% ------------------------------------------------------------------------
% RAAN
ax4 = nexttile(tl,4); grid(ax4,'on'); hold(ax4,'on');
plot(ax4,t_LEO_rel, rad2deg(unwrap(OM_LEO)), 'LineWidth',1.2,'Color',colLEO);
plot(ax4,t_GEO_rel, rad2deg(unwrap(OM_GEO)), 'LineWidth',1.2,'Color',colGEO);
xlabel(ax4,'Time [days]');
ylabel(ax4,'\Omega [deg]');
title(ax4,'RAAN (unwrapped, TLE-derived)');

% ------------------------------------------------------------------------
% Argument of perigee
ax5 = nexttile(tl,5); grid(ax5,'on'); hold(ax5,'on');
plot(ax5,t_LEO_rel, rad2deg(unwrap(om_LEO)), 'LineWidth',1.2,'Color',colLEO);
plot(ax5,t_GEO_rel, rad2deg(unwrap(om_GEO)), 'LineWidth',1.2,'Color',colGEO);
xlabel(ax5,'Time [days]');
ylabel(ax5,'\omega [deg]');
title(ax5,'Argument of perigee (unwrapped, TLE-derived)');

% ------------------------------------------------------------------------
% Mean anomaly
ax6 = nexttile(tl,6); grid(ax6,'on'); hold(ax6,'on');
plot(ax6,t_LEO_rel, rad2deg(unwrap(M_LEO)), 'LineWidth',1.2,'Color',colLEO);
plot(ax6,t_GEO_rel, rad2deg(unwrap(M_GEO)), 'LineWidth',1.2,'Color',colGEO);
xlabel(ax6,'Time [days]');
ylabel(ax6,'M [deg]');
title(ax6,'Mean anomaly (unwrapped, TLE-derived)');

% ------------------------------------------------------------------------
% GLOBAL LEGEND (outside tiles, no overlap)
lgd = legend(ax1,[hLEO hGEO],{'ENVISAT (LEO)','EWS-G1 (GEO/GSO)'});
lgd.Box = 'off';
lgd.Orientation = 'horizontal';
lgd.Units = 'normalized';
lgd.Position = [0.32 0.945 0.40 0.03];   % safe zone above tiles

% Optional global title (bold, if you want)
% title(tl,'Real data analysis (TLE-derived)','FontWeight','bold');



%% ========================================================================
% 10) FINAL NUMERICAL SUMMARY
% ========================================================================
fprintf('\n================ FINAL ORBIT SUMMARY (2BP) ===========\n');
fprintf('Nominal semi-major axis a_nom : %.3f km\n', a);
fprintf('Repeating semi-major axis a_rep (GT only) : %.3f km\n', a_repGT);
fprintf('Relative delta a : %.3e\n', (a_repGT - a)/a);
fprintf('====================================================\n');

toc;

%% ========================================================================
% LOCAL FUNCTIONS
% ========================================================================

function [lonp, latp] = gt_break_wrap(lon, lat, jump_deg)
lon = wrapTo180(lon(:));
lat = lat(:);
dlon = abs(diff(lon));
idxBreak = find(dlon > jump_deg);
lonp = lon; latp = lat;
for ii = numel(idxBreak):-1:1
    k = idxBreak(ii);
    lonp = [lonp(1:k); NaN; lonp(k+1:end)];
    latp = [latp(1:k); NaN; latp(k+1:end)];
end
end

function plot_gt_map_venus(texFile)
% Base map for longitude/latitude with optional Venus texture background.
hold off;
if exist(texFile,'file') == 2
    I = imread(texFile);
    imagesc([-180 180], [-90 90], I);
    set(gca,'YDir','normal');
    hold on;
    alpha(0.35);
else
    hold on;
end
grid on; box on;
xlim([-180 180]); ylim([-90 90]);
xticks(-180:60:180); yticks(-90:30:90);
xlabel('Longitude [deg]');
ylabel('Latitude [deg]');
set(gca,'FontSize',11,'LineWidth',1.0);
end
