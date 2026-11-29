%% ========================================================================
%  INTERPLANETARY EXPLORER MISSION
%  Venus (departure) → Earth (flyby) → Asteroid 2000 EP17 (arrival)
%  Assignment 1 – Orbital Mechanics Project
%  ------------------------------------------------------------------------
%  - Patched–conics model
%  - No planetary departure / arrival maneuvers (heliocentric Δv only)
%  - Earliest departure:    01/01/2030 00:00:00
%  - Latest arrival:        01/01/2060 00:00:00
%
%
%  NB: The 3 methods in this script have running times going from 10min to
%  a couple of hours. In the subfolder "values" there are the workspace 
%  corresponding to each method with the 3 hmin chosen and discussed in the 
%  report. To avoid running time this values can be uploaded in the workspace 
%  and then run sections 4-5-6-7.



%  ========================================================================
% 1. PRELIMINARY TIME–WINDOW ESTIMATION
% ========================================================================
clc
clear
close all

% IDs celestial bodies
id = [2, 3, 76148];

% Reference earliest departure date (calendar → MJD2000)
in_date = [2030,1,1,0,0,0]; 
tin2000 = date2mjd2000(in_date);
fin_date = [2060,1,1,0,0,0];
tfin2000 = date2mjd2000(fin_date);

clear in_date fin_date

%% ========================================================================
% 2. PORKCHOP ANALYSIS – VENUS → EARTH AND EARTH → ASTEROID 2000 EP17
% ========================================================================
clc
close all
tic

% Venus → Earth:
[~, mindv_VE, dates_VE, TminsVE] = porkchop(id(1), id(2), tin2000, tfin2000);

% Earth → 2000 EP17:
[~, mindv_EA, dates_EA, TminsEA] = porkchop(id(2), id(3), tin2000, tfin2000);

toc

%% ========================================================================
% 3.1. METHOD 01: RESEARCH AROUND LOCAL MINIMUMS DAYS
% ========================================================================
clc
tic

% FINDING TIMESPANS
timespan = Tspans(TminsVE, TminsEA, tin2000);

[~, dvmin, dates] = Method01(id, timespan);

tdep = date2mjd2000(dates(1, :));
tfby = date2mjd2000(dates(2, :));
tarr = date2mjd2000(dates(3, :));
toc

%% ========================================================================
% 3.2. METHOD 02: RESEARCH AROUND MEAN MIN-PERIOD DAYS
% ========================================================================
clc
tic

[Tmins, Tv, MeanTv] = Statistic(TminsVE, TminsEA);

[~, dvmin, dates] = Method02(id, tin2000, Tmins(1), Tmins(end), MeanTv);

tdep = date2mjd2000(dates(1, :));
tfby = date2mjd2000(dates(2, :));
tarr = date2mjd2000(dates(3, :));
toc

%% ========================================================================
% 3.3 GENERAL METHOD: RESEARCH IN THE TIME SPAN GIVEN
% ========================================================================
clc
tic

[~, dvmin, dates] = DVtravel(id, tin2000, tfin2000);

tdep = date2mjd2000(dates(1, :));
tfby = date2mjd2000(dates(2, :));
tarr = date2mjd2000(dates(3, :));
toc

%% ========================================================================
% 4. HELIOCENTRIC STATES ON THE REFINED TRAJECTORY
% ========================================================================

% Venus → Earth leg at refined epochs
[~, YV, YE1, at1, e1, i1, VI1, VF1] = deltaV(tdep, tfby, id(1), id(2));
YIT1 = [YV(1:3), VI1];
YFT1 = [YE1(1:3), VF1];

% Earth → Asteroid leg at refined epochs
[~, YE2, YA, at2, e2, i2, VI2, VF2] = deltaV(tfby, tarr, id(2), id(3));
YIT2 = [YE2(1:3), VI2];
YFT2 = [YA(1:3), VF2];

% Chosen flyby details
[dvfby, tPGA, rp, DVinf, YP1, YP2] = dvPGA2(VF1, VI2, id(2), tfby, i1, i2);

% manouvres costs
dvDEP = norm(VI1 - YV(4:6));    
dvARR = norm(YA(4:6) - VF2);
altitude = rp - astroConstants(23);

%% ========================================================================
% 5. FINAL NUMERICAL SUMMARY
% ========================================================================

fprintf('\n============== FINAL MISSION SOLUTION ==============\n');
fprintf('Venus departure            : %.1f (MJD2000) -> [%s]\n', tdep, datestr(datetime(dates(1, :))));
fprintf('Earth flyby                : %.1f (MJD2000) -> [%s]\n', tfby, datestr(datetime(dates(2, :))));
fprintf('Asteroid arrival           : %.1f (MJD2000) -> [%s]\n', tarr, datestr(datetime(dates(3, :))));
fprintf('\n');
fprintf('Venus –-> Earth Travel \n');
fprintf('ToF                        : %.1f days\n', (tfby - tdep));
fprintf('Semimajor axis             : %.1f km\n', at1);
fprintf('Eccentricity               : %.1f \n', e1);
fprintf('Inclination                : %.1f degrees\n', i1*180/pi);
fprintf('\n');
fprintf('Earth –-> Asteroid 2000 EP17 Travel \n');
fprintf('ToF                        : %.1f days\n', (tarr - tfby));
fprintf('Semimajor axis             : %.1f km\n', at2);
fprintf('Eccentricity               : %.1f \n', e2);
fprintf('Inclination                : %.1f degrees\n', i2*180/pi);
fprintf('\n');
fprintf('Flyby pericentre altitude  : %.1f km\n', altitude);
fprintf('Flyby pericentre radius    : %.1f km\n', rp);
fprintf('Fly-by duration            : %.1f days\n', tPGA);
fprintf('\n');
fprintf('Δv Venus – Earth           : %.3f km/s\n', dvDEP);
fprintf('Δv Earth – Asteroid        : %.3f km/s\n', dvARR);
fprintf('Δv PGA                     : %.3f km/s\n', dvfby);
fprintf('Δv at flyby                : %.3f km/s\n', DVinf);
fprintf('total Δv                   : %.3f km/s\n', dvmin);
fprintf('\n====================================================\n');


%% ========================================================================
% 6. HELIOCENTRIC TRAJECTORY PLOT
% ========================================================================
close all

% Time of flight in seconds along the refined arcs
Npts   = 1000;
ToF_VE = (tfby - tdep)*24*3600;
ToF_EA = (tarr - tfby)*24*3600;

% Sample heliocentric orbits of Venus, Earth, asteroid
tspan = linspace(tdep, tarr + 1000, Npts);
rV = zeros(Npts, 3);
rE = zeros(Npts, 3);
rA = zeros(Npts, 3);

for k = 1:Npts
    % Venus
    [kepV, muS] = uplanet(tspan(k), id(1));
    yVk = kep2car(kepV, muS);
    rV(k, :) = yVk(1:3); 

    % Earth
    [kepE, ~] = uplanet(tspan(k), id(2));
    yEk = kep2car(kepE, muS);
    rE(k, :) = yEk(1:3); 

    % Asteroid
    [kepA, ~, ~] = ephAsteroids(tspan(k), id(3));
    yAk = kep2car(kepA, muS);
    rA(k, :) = yAk(1:3); 
end

% Propagate transfer arcs (two-body Sun–spacecraft)
opts  = odeset('RelTol',1e-7,'AbsTol',1e-7);

tspan_VE = linspace(0, ToF_VE, Npts);
[~, Y_VE] = ode45(@(t,y) orbite(t,y,muS), tspan_VE, YIT1, opts);

tspan_EA = linspace(0, ToF_EA, Npts);
[~, Y_EA] = ode45(@(t,y) orbite(t,y,muS), tspan_EA, YIT2, opts);

% Plot heliocentric orbits and transfers
figure(); hold on; grid on; axis equal;
set(gca,'FontSize',10);

plot3(rV(:,1), rV(:,2), rV(:,3), 'Color',[0 0.7 0],'LineWidth',1.2);
plot3(rE(:,1), rE(:,2), rE(:,3), 'b','LineWidth',1.2);
plot3(rA(:,1), rA(:,2), rA(:,3), 'k--','LineWidth',1.2);

plot3(Y_VE(:,1), Y_VE(:,2), Y_VE(:,3), 'r','LineWidth',2.0);
plot3(Y_EA(:,1), Y_EA(:,2), Y_EA(:,3), 'm','LineWidth',2.0);

% Event markers
plot3(0, 0, 0, 'o', MarkerSize',8,'MarkerEdgeColor','k','MarkerFaceColor','y');
plot3(YIT1(1), YIT1(2), YIT1(3), 'o', 'MarkerSize',8,'MarkerEdgeColor','k','MarkerFaceColor',[0 0.8 0]);
plot3(YFT1(1), YFT1(2), YFT1(3), 'o', 'MarkerSize',8,'MarkerEdgeColor','k','MarkerFaceColor','b');
plot3(YFT2(1), YFT2(2), YFT2(3), 'o', 'MarkerSize',8,'MarkerEdgeColor','k','MarkerFaceColor','k');

xlabel('x [km]'); ylabel('y [km]'); zlabel('z [km]');
title('Heliocentric trajectory: Venus–Earth–Asteroid');

legend({'Venus orbit', 'Earth orbit', 'Asteroid orbit', 'Transfer Venus–Earth', 'Transfer Earth–Asteroid', ...
        'Sun', 'Venus departure', 'Earth flyby', 'Asteroid arrival'}, 'Location', 'bestoutside');
view(35,20);

%% ========================================================================
% 7. FLY-BY TRAJECTORY PLOT -- WORK IN PROGRESS
% ========================================================================
close all

muE = astroConstants(13);
tspan = linspace(0, tPGA*24*360/2, 1000);
options = odeset('RelTol', 1e-13, 'AbsTol', 1e-14);
[~, YT1] = ode113(@(t, y) orbite(t, y, muE), -tspan, YP1, options);
[~, YT2] = ode113(@(t, y) orbite(t, y, muE), tspan, YP2, options);

plot3(YT1(:,1), YT1(:,2), YT1(:,3), '-');
hold on
plot3(YT2(:,1), YT2(:,2), YT2(:,3), '-');
hold on
Earth3D();

xlabel('X [km]'); ylabel('Y [km]'); zlabel('Z [km]');
title('Heliocentric trajectory: Earth Fly-by');

legend({'First leg orbit', 'Second leg orbit'}, ...
        'Location', 'bestoutside');

view(35,20);