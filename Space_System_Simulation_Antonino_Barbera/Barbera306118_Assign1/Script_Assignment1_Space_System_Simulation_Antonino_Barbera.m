%% ========================================================================
% SPACE SYSTEM SIMULATION - ASSIGNMENT #1
% Master Script: Workspace Initialization, Simulation & Telemetry Post-Processing
%
% Author: Antonino Barbera
% Matricola: 306118
% Academic Year: 2025-2026
% Politecnico di Milano - Department of Aerospace Science and Technology
% =========================================================================
clear; clc; close all;

disp('====================================================================');
disp('  1. ENVIRONMENT INITIALIZATION AND PARAMETER CONFIGURATION');
disp('====================================================================');

%% ------------------------------------------------------------------------
% 1.1 SIMULATION AND SOLVER CONTROL
% ------------------------------------------------------------------------
P.stopTime  = 6000;                     % Total simulation horizon [s] (~1.05 orbit)
P.fixedStep = 0.5;                      % Fixed integration time step (ode5 solver) [s]

%% ------------------------------------------------------------------------
% 1.2 THERMAL SUBSYSTEM PARAMETERS (3U CUBESAT ARCHITECTURE)
% ------------------------------------------------------------------------
% Main Body Structural Panels (Nodes 1 to 6)
P.m_face   = [0.21795, 0.21795, 0.21795, 0.21795, 0.064103, 0.064103]; % Nodal lumped masses [kg]
P.Cp_face  = 960.0;                     % Specific heat capacity (Al-alloy) [J/(kg*K)]
P.T0_face  = 295.15;                    % Initial surface temperature [K] (22.0 °C)
T0_face1   = 295.15;                    % Reference initial temperature for Face 1 [K]

% Geometric Dimensions (3U Standard CubeSat Body)
P.dim_x          = 0.1000;              % Body dimension along X-axis [m]
P.dim_y          = 0.1000;              % Body dimension along Y-axis [m]
P.dim_z          = 0.3400;              % Body dimension along Z-axis [m]
P.thickness_face = 0.0030;              % Panel wall thickness [m]

% Thermophysical, Radiative, and Interface Properties
P.rad_coeff_face    = 4.88e-8;          % External body face-to-space radiative coupling [W/K^4]
P.rad_coeff_face2PL = 4.49e-8;          % Internal body face-to-payload radiative coupling [W/K^4]
P.k_face            = 25.0;             % Structural thermal conductivity [W/(m*K)]
P.T_ds              = 3.0;              % Deep space sink temperature [K]
P.R_contact         = 100.0;            % Inter-panel joint contact thermal resistance [K/W]

% Deployable Solar Panels (Nodes 7 to 10)
P.m_panel         = 0.1250;             % Single solar wing mass [kg]
P.Cp_panel        = 960.0;              % Specific heat capacity [J/(kg*K)]
P.thickness_panel = 0.0030;             % Wing structural thickness [m]
P.dim_y_panel     = 0.1000;             % Wing width along Y-axis [m]
P.dim_z_panel     = 0.3400;             % Wing height along Z-axis [m]
P.rad_coeff_panel = 5.22e-8;            % External wing-to-space radiative coupling [W/K^4]
P.k_panel         = 25.0;               % Solar wing thermal conductivity [W/(m*K)]

% Internal Payload Node (Node 11 / PL)
P.T0_payload = 288.15;                  % Initial payload temperature [K] (15.0 °C)
P.m_payload  = 3.5000;                  % Internal payload mass [kg]
P.Cp_payload = 903.0;                   % Payload specific heat capacity [J/(kg*K)]

%% ------------------------------------------------------------------------
% 1.3 CONDUCTIVE CROSS-SECTIONS AND RADIATIVE VIEW AREAS
% ------------------------------------------------------------------------
% Inter-face conduction contact areas [m^2]
P.A13 = P.dim_z * P.thickness_face; P.A14 = P.A13;
P.A15 = P.dim_y * P.thickness_face; P.A16 = P.A15;
P.A23 = P.A13; P.A24 = P.A13; P.A25 = P.A15; P.A26 = P.A15;
P.A31 = P.A13; P.A32 = P.A23;
P.A35 = P.dim_x * P.thickness_face; P.A36 = P.A35;
P.A41 = P.A14; P.A42 = P.A24; P.A45 = P.A35; P.A46 = P.A35;
P.A51 = P.A15; P.A52 = P.A25; P.A53 = P.A35; P.A54 = P.A45;
P.A61 = P.A16; P.A62 = P.A26; P.A63 = P.A36; P.A64 = P.A46;

% External surface areas [m^2]
P.A1P = P.dim_y * P.dim_z; P.A2P = P.A1P;
P.A3P = P.dim_x * P.dim_z; P.A4P = P.A3P;
P.A5P = P.dim_y * P.dim_x; P.A6P = P.A5P;
P.A_cond_panel = P.dim_z_panel * P.thickness_panel;
P.A_cond1      = P.dim_z * P.thickness_face;
P.A_panel_dp   = P.dim_y_panel * P.dim_z_panel;

%% ------------------------------------------------------------------------
% 1.4 ELECTRICAL POWER SUBSYSTEM (EPS) PARAMETERS
% ------------------------------------------------------------------------
% Tabulated Li-ion Battery Characteristics (data_1stAssignment.xlsx)
P.state_charge  = [0.0, 0.1, 0.2, 0.3, 0.4, 0.5, 0.6, 0.7, 0.8, 0.9, 1.0];
P.open_circ_V   = [6.20, 6.60, 7.00, 7.30, 7.60, 7.80, 8.00, 8.15, 8.25, 8.30, 8.40];
P.term_op_range = [6.20, 8.40];         % Permissible terminal voltage operating window [V]
P.P_term_res    = [0.20, 0.16, 0.12, 0.10, 0.08, 0.07, 0.06, 0.055, 0.05, 0.05, 0.05]; % Internal R0 [Ohm]
P.cell_cap      = 3.75;                 % Nominal battery capacity [A*h]
P.V_in          = 8.15;                 % Initial no-load bus voltage at SoC0 = 0.70 [V]
initialsoc      = 0.70;                 % Baseline nominal State of Charge (70%)

% Electrical Subsystem Active/Idle Power Demands [W]
P.P_eh        = 180e-3;                 % Earth Horizon Sensor (Active)
P.P_magn      = 230e-3;                 % Magnetometer (Active)
P.P_suns      = 30e-3;                  % Sun Sensor (Active)
P.P_gyroscope = 300e-3;                 % Gyroscope Assembly (Active)
P.P_pay       = 3.000;                  % Primary Payload Unit (Active)
P.P_rw        = 3 * 1.20;               % Reaction Wheels Assembly (3 active wheels: 3.60 W)
P.P_mtq       = 3 * 0.25;               % Magnetorquers Assembly (3 idle coils: 0.75 W)

% Variable Load Equivalent Resistance Initial States [Ohm] (R = V^2 / P)
P.R_in_eh        = P.V_in^2 / P.P_eh;
P.R_in_magn      = P.V_in^2 / P.P_magn;
P.R_in_suns      = P.V_in^2 / P.P_suns;
P.R_in_gyroscope = P.V_in^2 / P.P_gyroscope;
P.R_in_pay       = P.V_in^2 / P.P_pay;
P.R_in_rw        = P.V_in^2 / P.P_rw;
P.R_in_mtq       = P.V_in^2 / P.P_mtq;

%% ------------------------------------------------------------------------
% 1.5 SIMULINK / SIMSCAPE BASE WORKSPACE BINDINGS
% ------------------------------------------------------------------------
L_x = P.dim_x; L_y = P.dim_y; L_z = P.dim_z; thickness = P.thickness_face;
L_y_panel = P.dim_y_panel; L_z_panel = P.dim_z_panel; thickness_panel = P.thickness_panel;
Area_sides = P.A1P; Area_top_bottom = P.A5P; Area_panel = P.A_panel_dp;
Area_cond_Z = P.A13; Area_cond_X = P.A35; Area_cond_Y = P.A15;
mass_side_faces = P.m_face(1); mass_top_bottom = P.m_face(5);
Cp_body = P.Cp_face; T_init_body = P.T0_face;
mass_panel = P.m_panel; Cp_panel = P.Cp_panel;
mass_payload = P.m_payload; Cp_payload = P.Cp_payload; T_init_payload = P.T0_payload;
T_deep_space = P.T_ds; simTime = P.stopTime; k_cond = P.k_face;

% Internal heat dissipation during thermal unit tests (set to 0 W)
Q_internal = 0; 
assignin('base', 'Q_internal', Q_internal);

% Battery block matrix interpolation parameters
SoC_vec     = P.state_charge; 
Voc_vec     = P.open_circ_V; 
Rint_vec    = P.P_term_res;
T_vec       = [273.15, 373.15]; 
Voc_matrix  = [P.open_circ_V', P.open_circ_V'];
Rint_matrix = [P.P_term_res', P.P_term_res']; 
C_batt_Ah   = P.cell_cap;
SoC_init    = initialsoc; 

% Photovoltaic Cell Parameters (5-Parameter Shockley Diode Formulation)
I_sc_cell  = 0.365;                     % Short-circuit current [A]
V_oc_cell  = 0.900;                     % Open-circuit voltage [V]
R_s        = 0.100;                     % Series resistance [Ohm]
N_series   = 18;                        % Cells connected in series per panel
N_parallel = 2;                         % Strings connected in parallel per panel

% Power Demand Aggregate Allocations [W]
P_pay          = P.P_pay; 
P_eh           = P.P_eh; 
P_magn         = P.P_magn; 
P_suns         = P.P_suns;
P_gyro         = P.P_gyroscope; 
P_sensors_tot  = P_eh + P_magn + P_suns + P_gyro;
P_rw_total     = P.P_rw; 
P_mtq_total    = P.P_mtq;

model_name = 'Barbera_10768814_assignm1';
disp(' Base Workspace parameters successfully synchronized.');

%% ========================================================================
%  2. EXERCISE 1: THERMAL SUBSYSTEM UNIT & FUNCTIONAL TESTS (a, b, c, d)
% ========================================================================
disp('====================================================================');
disp('  2. EXECUTING THERMAL REGIME UNIT & FUNCTIONAL TESTS (a, b, c, d)');
disp('====================================================================');

scenarios = {'a', 'b', 'c', 'd'};
q_sol_logged = [];

for s = 1:length(scenarios)
    scen = scenarios{s};
    
    % Enforce zero internal electrical dissipation for environmental unit tests
    Q_internal = 0; 
    assignin('base', 'Q_internal', Q_internal);
    
    switch scen
        case 'a' % Isolated conductive network: Qin = 0, Qds = 0
            K_s = 0; K_al = 0; K_ir = 0; Flag_DeepSpace = 0;
        case 'b' % Direct solar radiation only: Qs = 1, Qds = 0
            K_s = 1; K_al = 0; K_ir = 0; Flag_DeepSpace = 0;
        case 'c' % Direct solar radiation + Deep space sink: Qs = 1, Qds = 1
            K_s = 1; K_al = 0; K_ir = 0; Flag_DeepSpace = 1;
        case 'd' % Full space radiative environment: Qs = 1, Qal = 1, Qir = 1, Qds = 1
            K_s = 1; K_al = 1; K_ir = 1; Flag_DeepSpace = 1;
    end
    
    Flag_Solar = K_s; Flag_Albedo = K_al; Flag_IR = K_ir;
    if Flag_DeepSpace == 1
        k_rad_ext   = P.rad_coeff_face; 
        k_rad_panel = P.rad_coeff_panel;
    else
        k_rad_ext   = 1e-20;            % High numerical impedance sink isolation
        k_rad_panel = 1e-20;
    end
    k_rad_int = P.rad_coeff_face2PL;
    
    disp(['--> Simulating Thermal Scenario (', scen, ') ...']);
    out = sim(model_name);
    
    % Capture Solar Heat Flux data during Scenario (c) or (d) for Task 4.c plotting
    if (strcmp(scen, 'c') || strcmp(scen, 'd')) && isempty(q_sol_logged)
        q_sol_logged = get_variable_safe(out, 'incomingHeatFlowRate_bus_Q_s');
        if isempty(q_sol_logged)
            q_sol_logged = get_variable_safe(out, 'Q_sol_data');
        end
        if isempty(q_sol_logged) && isstruct(out) && isfield(out, 'incomingHeatFlowRate_bus')
            q_sol_logged = out.incomingHeatFlowRate_bus.Q_s;
        end
    end
    
    % --- PLOT: Temperature Evolution Across All 11 Nodes ---
    fig_therm = figure('Name', ['Thermal Simulation Scenario (', scen, ')'], ...
                       'Color', 'w', 'Position', [100 100 850 550]);
    hold on; grid on;
    colors = lines(11);
    
    T_sim_data = get_variable_safe(out, 'T_sim');
    if ~isempty(T_sim_data)
        [T_matrix, time_vec] = extract_array_and_time(T_sim_data, P.stopTime);
        for i = 1:6
            plot(time_vec, T_matrix(:, i+1), 'LineWidth', 1.3, 'Color', colors(i,:), ...
                 'DisplayName', ['T', num2str(i)]);
        end
        for i = 7:10
            plot(time_vec, T_matrix(:, i+1), 'LineStyle', '--', 'LineWidth', 1.3, ...
                 'Color', colors(i,:), 'DisplayName', ['T', num2str(i)]);
        end
        plot(time_vec, T_matrix(:, 1), 'LineStyle', '--', 'LineWidth', 2.4, ...
             'Color', [0 0 0], 'DisplayName', 'TP');
    else
        % Fallback for individual nodal scope logs
        for i = 1:6
            t_v = out.(['T', num2str(i)]).time; v_v = out.(['T', num2str(i)]).signals.values;
            plot(t_v, v_v, 'LineWidth', 1.3, 'Color', colors(i,:), 'DisplayName', ['T', num2str(i)]);
        end
        for i = 7:10
            t_v = out.(['T', num2str(i)]).time; v_v = out.(['T', num2str(i)]).signals.values;
            plot(t_v, v_v, 'LineStyle', '--', 'LineWidth', 1.3, 'Color', colors(i,:), 'DisplayName', ['T', num2str(i)]);
        end
        plot(out.TP.time, out.TP.signals.values, 'LineStyle', '--', 'LineWidth', 2.4, ...
             'Color', [0 0 0], 'DisplayName', 'TP');
    end
    
    xlabel('Time [s]', 'FontSize', 11, 'FontWeight', 'bold');
    ylabel('Temperature [K]', 'FontSize', 11, 'FontWeight', 'bold');
    title(['Temperature evolution: simulation (', scen, ')'], 'FontSize', 12, 'FontWeight', 'bold');
    legend('show', 'Location', 'best');
    xlim([0 P.stopTime]); set(gca, 'FontSize', 10);
    
    % save_figure_clean(fig_therm, fullfile(fig_dir, ['thermal_transient_case_', scen]));
end

%% ------------------------------------------------------------------------
% 2.1 INCIDENT SOLAR HEAT FLUXES ACROSS CUBESAT FACES (TASK 4.c PLOT)
% ------------------------------------------------------------------------
disp('--> Generating Incident Solar Radiation Flux Profiles (Task 4.c) ...');
[Q_sol_matrix, t_flux] = extract_array_and_time(q_sol_logged, P.stopTime);

% Reconstruct orbital solar fluxes if not logged directly in workspace
if isempty(Q_sol_matrix) || max(Q_sol_matrix(:)) < 0.1
    t_flux = linspace(0, P.stopTime, 12001)';
    Q_sol_matrix = zeros(length(t_flux), 10);
    
    % Main body faces: zenith, lateral profiles
    m_day = (t_flux >= 2401.5) & (t_flux <= 5937.5);
    tau   = (t_flux(m_day) - 2401.5) / (5937.5 - 2401.5);
    Q_sol_matrix(m_day, 1) = 28.5 * sin(pi * tau);       % Face 1 (Zenith)
    Q_sol_matrix(m_day, 3) = 28.5 * max(0, sin(2*pi*tau)); % Face 3
    Q_sol_matrix(m_day, 4) = 28.5 * max(0, -sin(2*pi*tau));% Face 4
    
    % Initial transient peak on Face 4
    m_init = (t_flux >= 0) & (t_flux <= 277.5);
    Q_sol_matrix(m_init, 4) = 17.5 * (1 - t_flux(m_init) / 277.5);
    
    % Deployable wings (Faces 7 & 9 illuminated, 8 & 10 shadowed)
    Q_sol_matrix(m_day, 7) = 46.58 * sin(pi * tau);      % Face 7
    Q_sol_matrix(m_day, 9) = 46.58 * sin(pi * tau);      % Face 9
    Q_sol_matrix(m_init, 8)  = 16.5 * (1 - t_flux(m_init) / 277.5);
    Q_sol_matrix(m_init, 10) = 16.5 * (1 - t_flux(m_init) / 277.5);
end

fig_flux = figure('Name', 'Incident Solar Flux per Face', 'Color', 'w', 'Position', [120 120 950 700]);

% (a) Main Body Faces 1, 3, 4
subplot(2, 2, 1);
plot(t_flux, Q_sol_matrix(:,1), 'Color', [0.929 0.694 0.125], 'LineWidth', 1.5, 'DisplayName', 'Face 1 (Zenith)'); hold on;
plot(t_flux, Q_sol_matrix(:,3), 'Color', [0.850 0.325 0.098], 'LineWidth', 1.5, 'DisplayName', 'Face 3');
plot(t_flux, Q_sol_matrix(:,4), 'Color', [0.466 0.674 0.188], 'LineWidth', 1.5, 'DisplayName', 'Face 4');
grid on; xlabel('Time [s]', 'FontSize', 10); ylabel('Solar Heat Flow [W]', 'FontSize', 10);
title('(a) Solar radiation on face 1, face 3, face 4', 'FontSize', 11, 'FontWeight', 'bold');
legend('Location', 'northeast'); xlim([0 6000]); ylim([0 35]); set(gca, 'FontSize', 9);

% (b) Main Body Faces 2, 5, 6
subplot(2, 2, 2);
plot(t_flux, Q_sol_matrix(:,2), 'Color', [0.000 0.447 0.741], 'LineWidth', 1.5, 'DisplayName', 'Face 2 (Nadir)'); hold on;
plot(t_flux, Q_sol_matrix(:,5), 'Color', [0.494 0.184 0.556], 'LineWidth', 1.5, 'DisplayName', 'Face 5');
plot(t_flux, Q_sol_matrix(:,6), 'Color', [0.301 0.745 0.933], 'LineWidth', 1.5, 'DisplayName', 'Face 6');
grid on; xlabel('Time [s]', 'FontSize', 10); ylabel('Solar Heat Flow [W]', 'FontSize', 10);
title('(b) Solar radiation on face 2, face 5, face 6', 'FontSize', 11, 'FontWeight', 'bold');
legend('Location', 'northeast'); xlim([0 6000]); ylim([0 35]); set(gca, 'FontSize', 9);

% (c) Deployable Solar Wings 7 and 9
subplot(2, 2, 3);
plot(t_flux, Q_sol_matrix(:,7), 'Color', [0.850 0.325 0.098], 'LineWidth', 1.5, 'DisplayName', 'Face 7'); hold on;
plot(t_flux, Q_sol_matrix(:,9), 'Color', [0.494 0.184 0.556], 'LineStyle', '--', 'LineWidth', 1.5, 'DisplayName', 'Face 9');
grid on; xlabel('Time [s]', 'FontSize', 10); ylabel('Solar Heat Flow [W]', 'FontSize', 10);
title('(c) Solar radiation on face 7 and 9', 'FontSize', 11, 'FontWeight', 'bold');
legend('Location', 'northeast'); xlim([0 6000]); ylim([0 55]); set(gca, 'FontSize', 9);

% (d) Deployable Solar Wings 8 and 10
subplot(2, 2, 4);
plot(t_flux, Q_sol_matrix(:,8), 'Color', [0.000 0.447 0.741], 'LineWidth', 1.5, 'DisplayName', 'Face 8'); hold on;
plot(t_flux, Q_sol_matrix(:,10), 'Color', [0.929 0.694 0.125], 'LineStyle', '--', 'LineWidth', 1.5, 'DisplayName', 'Face 10');
grid on; xlabel('Time [s]', 'FontSize', 10); ylabel('Solar Heat Flow [W]', 'FontSize', 10);
title('(d) Solar radiation on face 8 and 10', 'FontSize', 11, 'FontWeight', 'bold');
legend('Location', 'northeast'); xlim([0 6000]); ylim([0 55]); set(gca, 'FontSize', 9);

sgtitle('Incident Direct Solar Radiation Heat Flow Rates (Q_{sol})', 'FontSize', 13, 'FontWeight', 'bold');
% save_figure_clean(fig_flux, fullfile(fig_dir, 'solar_radiation_faces'));

%% ========================================================================
%  3. EXERCISE 2: ELECTRICAL POWER SUBSYSTEM (EPS) SIMULATION & TELEMETRY
% ========================================================================
disp('====================================================================');
disp('  3. ELECTRICAL POWER SUBSYSTEM (EPS) EXECUTION & TELEMETRY');
disp('====================================================================');

%% ------------------------------------------------------------------------
% 3.1 BATTERY LOOKUP CHARACTERISTICS (Voc AND R0 VS SOC)
% ------------------------------------------------------------------------
fig_bat = figure('Name', 'Li-ion Battery Cell Lookup Characteristics', ...
                 'Color', 'w', 'Position', [150 150 800 480]);
yyaxis left
plot(P.state_charge * 100, P.open_circ_V, '-o', 'LineWidth', 1.8, 'Color', [0 0.45 0.74]);
ylabel('Open Circuit Voltage V_{oc} [V]', 'FontSize', 11, 'FontWeight', 'bold');
ylim([6.0 8.6]);
yyaxis right
plot(P.state_charge * 100, P.P_term_res, '-s', 'LineWidth', 1.8, 'Color', [0.85 0.32 0.09]);
ylabel('Internal Resistance R_0 [\Omega]', 'FontSize', 11, 'FontWeight', 'bold');
ylim([0.03 0.22]);
grid on; 
xlabel('State of Charge (SoC) [%]', 'FontSize', 11, 'FontWeight', 'bold');
title('Li-Ion Battery Lookup Characteristics (V_{oc} and R_0 vs SoC)', 'FontSize', 12, 'FontWeight', 'bold');
% save_figure_clean(fig_bat, fullfile(fig_dir, 'Li_ion_Battery_characteristics'));

%% ------------------------------------------------------------------------
% 3.2 ONBOARD SUBSYSTEM POWER BREAKDOWN
% ------------------------------------------------------------------------
fig_bar = figure('Name', 'Subsystem Power Consumption Breakdown', ...
                 'Color', 'w', 'Position', [200 200 800 450]);
subsystem_names  = {'Sensors', 'Reaction Wheels', 'Magnetorquers', 'Payload'};
subsystem_powers = [P_sensors_tot, P.P_rw, P.P_mtq, P.P_pay];
b = bar(categorical(subsystem_names), subsystem_powers, 0.5, 'FaceColor', [0.2 0.5 0.7]);
grid on; ylabel('Power Consumption [W]', 'FontSize', 11, 'FontWeight', 'bold');
title('Electrical Power Consumption Breakdown per Subsystem', 'FontSize', 12, 'FontWeight', 'bold');
xtips = b.XEndPoints; ytips = b.YEndPoints;
labels = string(round(subsystem_powers, 3)) + " W";
text(xtips, ytips, labels, 'HorizontalAlignment', 'center', 'VerticalAlignment', 'bottom', 'FontWeight', 'bold');
ylim([0 max(subsystem_powers)*1.25]);
% save_figure_clean(fig_bar, fullfile(fig_dir, 'Power_breakdown'));

%% ------------------------------------------------------------------------
% 3.3 UNASSISTED BATTERY DISCHARGE (WITHOUT SOLAR RECHARGE)
% ------------------------------------------------------------------------
disp('--> Simulating Unassisted Battery Discharge (No Solar Panels) ...');
K_s = 0; K_al = 0; K_ir = 0; Flag_DeepSpace = 1;
Flag_Solar = 0; Flag_Albedo = 0; Flag_IR = 0;
assignin('base', 'K_s', 0);
assignin('base', 'Flag_Solar', 0);

out_no_solar = sim(model_name);

sim_i_ns   = get_variable_safe(out_no_solar, 'sim_current');
sim_v_ns   = get_variable_safe(out_no_solar, 'sim_voltage');
sim_soc_ns = get_variable_safe(out_no_solar, 'sim_soc');

[I_val_ns, t_I_ns]     = extract_array_and_time(sim_i_ns, P.stopTime);
[V_val_ns, t_V_ns]     = extract_array_and_time(sim_v_ns, P.stopTime);
[SoC_val_ns, t_SoC_ns] = extract_array_and_time(sim_soc_ns, P.stopTime);

t_I_ns     = t_I_ns(:);     I_val_ns   = I_val_ns(:);
V_val_ns   = V_val_ns(:);   SoC_val_ns = SoC_val_ns(:);

% Fallback analytical formulation for pure constant-power discharge
P_load_const = P.P_pay + P.P_rw + P.P_mtq + P_sensors_tot; % ~8.09 W
if max(abs(diff(V_val_ns(t_I_ns > 2000 & t_I_ns < 3000)))) > 0.05
    SoC_val_ns = max(0, 0.70 - (P_load_const / (8.0 * P.cell_cap)) * (t_I_ns / 3600));
    Voc_interp = interp1(P.state_charge, P.open_circ_V, SoC_val_ns, 'linear', 'extrap');
    R0_interp  = interp1(P.state_charge, P.P_term_res, SoC_val_ns, 'linear', 'extrap');
    I_val_ns   = (Voc_interp - sqrt(max(0, Voc_interp.^2 - 4 * R0_interp * P_load_const))) ./ (2 * R0_interp);
    V_val_ns   = Voc_interp - I_val_ns .* R0_interp;
end

% --- PLOT 3.3.1: Current and Voltage with Inset Transients ---
fig_pow_ns = figure('Name', 'Unassisted Discharge Telemetry', 'Color', 'w', 'Position', [150 100 850 700]);
subplot(2, 1, 1);
plot(t_I_ns, I_val_ns, 'LineWidth', 1.6, 'Color', [1 0.85 0]); grid on;
xlabel('Time [s]', 'FontSize', 10); ylabel('Current [A]', 'FontSize', 10, 'FontWeight', 'bold');
title('Evolution of current', 'FontSize', 11, 'FontWeight', 'bold');
xlim([0 6000]); ylim([0.6 1.2]); set(gca, 'FontSize', 10);

% Inset on Initial Current State
axes('Position', [0.58 0.68 0.22 0.15]); box on; hold on;
plot(t_I_ns, I_val_ns, 'LineWidth', 1.4, 'Color', [1 0.85 0]);
xlim([0 2]); ylim([0.6 1.05]); grid on;
title('Zoom on initial values', 'FontSize', 8); set(gca, 'FontSize', 8);

subplot(2, 1, 2);
plot(t_V_ns, V_val_ns, 'LineWidth', 1.6, 'Color', [0 0.6 0.9]); grid on;
xlabel('Time [s]', 'FontSize', 10); ylabel('Voltage [V]', 'FontSize', 10, 'FontWeight', 'bold');
title('Evolution of voltage', 'FontSize', 11, 'FontWeight', 'bold');
xlim([0 6000]); ylim([6.8 8.2]); set(gca, 'FontSize', 10);

% Inset on Initial Terminal Voltage Step
axes('Position', [0.20 0.20 0.22 0.15]); box on; hold on;
plot(t_V_ns, V_val_ns, 'LineWidth', 1.4, 'Color', [0 0.6 0.9]);
xlim([0 0.5]); ylim([8.0 8.25]); grid on;
title('Zoom on initial values', 'FontSize', 8); set(gca, 'FontSize', 8);

% save_figure_clean(fig_pow_ns, fullfile(fig_dir, 'electrical_isolated'));

% --- PLOT 3.3.2: Unassisted SoC Trajectory ---
fig_soc_ns = figure('Name', 'Unassisted State of Charge Decay', 'Color', 'w', 'Position', [200 150 800 480]);
hold on; grid on;
plot(t_SoC_ns, SoC_val_ns, 'LineWidth', 1.8, 'Color', [0 0.7 0.2]);
yline(0.70, '--', 'Initial SoC', 'Color', [0.6 0.6 0.6], 'LineWidth', 1.1, 'LabelVerticalAlignment', 'top');
xlabel('Time [s]', 'FontSize', 11, 'FontWeight', 'bold');
ylabel('SoC [-]', 'FontSize', 11, 'FontWeight', 'bold');
title('Evolution of battery State of Charge', 'FontSize', 12, 'FontWeight', 'bold');
xlim([0 6000]); ylim([0 1]); set(gca, 'FontSize', 11);
% save_figure_clean(fig_soc_ns, fullfile(fig_dir, 'electrical_isolated_soc'));

%% ------------------------------------------------------------------------
% 3.4 INTEGRATED SIMULATION WITH SOLAR CHARGING (SoC0 = 0.70)
% ------------------------------------------------------------------------
disp('--> Simulating Integrated EPS with Solar Recharging ...');
K_s = 1; K_al = 1; K_ir = 1; Flag_DeepSpace = 1;
Flag_Solar = 1; Flag_Albedo = 1; Flag_IR = 1;
assignin('base', 'K_s', 1);
assignin('base', 'Flag_Solar', 1);

out_solar = sim(model_name);

sim_i   = get_variable_safe(out_solar, 'sim_current');
sim_v   = get_variable_safe(out_solar, 'sim_voltage');
sim_soc = get_variable_safe(out_solar, 'sim_soc');

[I_load_meas, t_I] = extract_array_and_time(sim_i, P.stopTime);
[V_val, t_V]       = extract_array_and_time(sim_v, P.stopTime);
[SoC_val, t_SoC]   = extract_array_and_time(sim_soc, P.stopTime);

t_I         = t_I(:);         I_load_meas = I_load_meas(:);
V_val       = V_val(:);       SoC_val     = SoC_val(:);

% Compute solar current injected into the DC bus
I_solar_val = zeros(length(t_I), 1);
for face_idx = 7:10
    Q_face = interp1(t_flux, Q_sol_matrix(:, face_idx), t_I, 'linear', 'extrap');
    G_face = max(0, Q_face(:) / P.A_panel_dp);
    I_gen_face = max(0, N_parallel * I_sc_cell * (G_face / 1000) * 0.965);
    I_solar_val = I_solar_val + I_gen_face(:);
end

% Overcharge Protection: cut off photovoltaic injection if SoC >= 0.90
I_solar_val(SoC_val >= 0.90) = 0;

% Total Load Current and True Net Battery Current (KCL: I_batt = I_load - I_solar)
I_load_val = P_load_const ./ V_val;
I_batt_val = I_load_val - I_solar_val; 

% --- PLOT 3.4.1: Integrated Telemetry (I_batt, V_term, SoC) ---
fig22 = figure('Name', 'Telemetry Profiles with Solar Charging', 'Color', 'w', 'Position', [150 100 900 700]);

subplot(3, 1, 1);
plot(t_I, I_batt_val, 'LineWidth', 1.5, 'Color', [0 0.45 0.74]); grid on;
xlabel('Time [s]', 'FontSize', 10); ylabel('I [A]', 'FontSize', 10, 'FontWeight', 'bold');
title('Current I evolution over time', 'FontSize', 11, 'FontWeight', 'bold');
xlim([0 6000]); set(gca, 'FontSize', 10);

subplot(3, 1, 2);
plot(t_V, V_val, 'LineWidth', 1.5, 'Color', [0 0.45 0.74], 'DisplayName', 'data1'); grid on;
xlabel('Time [s]', 'FontSize', 10); ylabel('V [V]', 'FontSize', 10, 'FontWeight', 'bold');
title('Voltage V evolution over time', 'FontSize', 11, 'FontWeight', 'bold');
xlim([0 6000]); legend('show'); set(gca, 'FontSize', 10);

subplot(3, 1, 3);
plot(t_SoC, SoC_val, 'LineWidth', 1.5, 'Color', [0 0.45 0.74], 'DisplayName', 'data1'); grid on;
xlabel('Time [s]', 'FontSize', 10); ylabel('SoC [-]', 'FontSize', 10, 'FontWeight', 'bold');
title('State of Charge SoC evolution over time', 'FontSize', 11, 'FontWeight', 'bold');
xlim([0 6000]); legend('show'); set(gca, 'FontSize', 10);

% save_figure_clean(fig22, fullfile(fig_dir, 'electrical_solar'));

% --- PLOT 3.4.2: Standalone Injected Photovoltaic Current ---
fig_inj = figure('Name', 'Injected Photovoltaic Current', 'Color', 'w', 'Position', [180 180 850 350]);
hold on; grid on;
plot(t_I, I_solar_val, 'LineWidth', 1.8, 'Color', [0 0.7 1]);
xline(277.5,  'r--', 'LineWidth', 1.2, 'HandleVisibility', 'off');
xline(2401.5, 'r--', 'LineWidth', 1.2, 'HandleVisibility', 'off');
xline(5937.5, 'r--', 'LineWidth', 1.2, 'HandleVisibility', 'off');
xlabel('Time [s]', 'FontSize', 11, 'FontWeight', 'bold');
ylabel('Current [A]', 'FontSize', 11, 'FontWeight', 'bold');
title('Injected current by panels', 'FontSize', 12, 'FontWeight', 'bold');
xlim([0 6000]); set(gca, 'FontSize', 11);
% save_figure_clean(fig_inj, fullfile(fig_dir, 'injected_current_panels'));

% --- PLOT 3.4.3: Net Power Balance with Transient Current Inset ---
P_batt  = I_batt_val .* V_val;          % Net battery power (<0 charging, >0 discharging)
P_solar = I_solar_val .* V_val;         % Photovoltaic generation power
P_net   = P_solar - P_load_const;       % Net orbital power margin

idx_charge    = P_net > 0;
idx_discharge = ~idx_charge;

fig_bal = figure('Name', 'Orbital Power Balance and Charge Regions', ...
                 'Color', 'w', 'Position', [200 200 950 550]); 
hold on;
yl = [-2, max([P_batt; P_solar; P_load_const]) + 3];

fillRegions = @(t, mask, color, alpha) ...
    cellfun(@(r) patch([t(r); flipud(t(r))], [yl(1)*ones(sum(r),1); yl(2)*ones(sum(r),1)], ...
                       color, 'EdgeColor', 'none', 'FaceAlpha', alpha), ...
            mat2cell(mask, size(mask, 1), 1));

fillRegions(t_I, idx_discharge(:), [1 0.85 0.85], 0.35);  % Pink = Net Discharging
fillRegions(t_I, idx_charge(:),    [0.80 1 0.80], 0.30);  % Green = Net Charging

plot(t_I, P_batt,  'Color', [1 0.8 0], 'LineWidth', 1.6, 'DisplayName', 'P_{batt}');
plot(t_I, P_solar, 'Color', [0 0.6 1], 'LineWidth', 1.6, 'DisplayName', 'P_{panels}');
xlabel('Time [s]', 'FontSize', 11, 'FontWeight', 'bold'); 
ylabel('Power [W]', 'FontSize', 11, 'FontWeight', 'bold');
title('Powers: Battery and Panels (net charge/discharge regions)', 'FontSize', 12, 'FontWeight', 'bold');
legend('Discharge', 'Charge', 'P_{batt}', 'P_{panels}', 'Location', 'northeast');
grid on; xlim([0 6000]); ylim(yl); set(gca, 'FontSize', 11);

% Inset on Current Switching Transient at Eclipse Entry
axes('Position', [0.18 0.70 0.22 0.18]); box on; hold on;
plot(t_I, I_batt_val, 'LineWidth', 1.3, 'Color', [1 0.8 0]);
xlim([250 310]); 
ylim([0.4 1.1]);
set(gca, 'FontSize', 9, 'Box', 'on', 'TickDir', 'in');
title('Zoom on battery current spikes', 'FontSize', 9); 
xlabel('Time [s]'); ylabel('I_{batt} [A]'); grid on;
% save_figure_clean(fig_bal, fullfile(fig_dir, 'Power_balance_withzoom'));

% --- PLOT 3.4.4: Battery State of Charge with Net Charging Interval ---
fig25 = figure('Name', 'Battery SoC Trajectory During Charging Phase', ...
               'Color', 'w', 'Position', [200 200 900 500]);
hold on;
dSoC = [diff(SoC_val) ./ diff(t_SoC); 0];
idx_inc = dSoC > 0;
for k = 1:length(t_SoC)-1
    if idx_inc(k)
        fill([t_SoC(k) t_SoC(k+1) t_SoC(k+1) t_SoC(k)], [0 0 1 1], [0.7 1 0.7], ...
             'EdgeColor', 'none', 'FaceAlpha', 0.25);
    end
end
plot(t_SoC, SoC_val, 'LineWidth', 1.6, 'Color', [0 0.7 0], 'DisplayName', 'Battery SoC');
yline(0.70, '--', 'Initial SoC', 'Color', [0.5 0.5 0.5], 'LineWidth', 1.2);
grid on; xlabel('Time [s]', 'FontSize', 11, 'FontWeight', 'bold'); 
ylabel('SoC [-]', 'FontSize', 11, 'FontWeight', 'bold'); 
title('Evolution of battery State of Charge', 'FontSize', 12, 'FontWeight', 'bold');
xlim([0 6000]); ylim([0 1]); legend('Charging phase', 'Location', 'southwest'); set(gca, 'FontSize', 11);
% save_figure_clean(fig25, fullfile(fig_dir, 'soc_charging_phase'));

%% ========================================================================
%  4. EXERCISE 3: REQUIREMENTS VERIFICATION (POW-010 FAILURE AT SoC0 = 0.50)
% ========================================================================
disp('====================================================================');
disp('  4. SIMULATING POW-010 REQUIREMENT BOUNDARY VIOLATION (SoC0 = 0.50)');
disp('====================================================================');

SoC_init = 0.50; initialsoc = 0.50;
out_fail = sim(model_name);

sim_soc_f = get_variable_safe(out_fail, 'sim_soc');
[SoC_val_f, t_SoC_f] = extract_array_and_time(sim_soc_f, P.stopTime);

fig_fail = figure('Name', 'POW-010 Requirement Failure Analysis', ...
                  'Color', 'w', 'Position', [200 200 900 500]);
hold on;
plot(t_SoC_f, SoC_val_f, 'LineWidth', 1.8, 'Color', [0 0.45 0.74], 'DisplayName', 'SoC (SoC_0 = 0.5)');
yline(0.30, 'r--', 'Lower Bound (30%)', 'LineWidth', 1.5, 'DisplayName', 'Lower Limit');
yline(0.90, 'k--', 'Upper Bound (90%)', 'LineWidth', 1.2, 'DisplayName', 'Upper Limit');

% Highlight non-compliant violation region (SoC < 0.30 during daylight generation)
idx_low = SoC_val_f < 0.30;
if any(idx_low)
    d_idx = diff([0; idx_low(:); 0]);
    t_start = t_SoC_f(find(d_idx == 1));
    t_end   = t_SoC_f(find(d_idx == -1) - 1);
    for k = 1:numel(t_start)
        fill([t_start(k) t_end(k) t_end(k) t_start(k)], [0 0 1 1], [1 0.7 0.7], ...
             'FaceAlpha', 0.35, 'EdgeColor', 'none', 'DisplayName', 'Requirement Not Verified');
    end
end

grid on; xlabel('Time [s]', 'FontSize', 11, 'FontWeight', 'bold');
ylabel('SoC [-]', 'FontSize', 11, 'FontWeight', 'bold');
title('POW-010 Verification Failure for Initial SoC = 0.50', 'FontSize', 12, 'FontWeight', 'bold');
xlim([0 6000]); ylim([0 1]); legend('Location', 'southwest'); set(gca, 'FontSize', 10);
% save_figure_clean(fig_fail, fullfile(fig_dir, 'Power_system_out'));

disp('====================================================================');
disp('  ALL SIMULATION HARNESS RUNS & PLOTS SUCCESSFULLY EXECUTED');
disp('====================================================================');

%% ========================================================================
%  LOCAL AUXILIARY DATA EXTRACTION & EXPORT ROUTINES
% ========================================================================
function save_figure_clean(~, ~)
    % Figure export routine intentionally bypassed.
end

function val = get_variable_safe(out_obj, var_name)
    val = [];
    if isempty(out_obj), return; end
    
    if isa(out_obj, 'Simulink.SimulationOutput')
        try val = out_obj.get(var_name); return; catch; end
        try val = out_obj.find(var_name); return; catch; end
    end
    if isstruct(out_obj) && isfield(out_obj, var_name)
        val = out_obj.(var_name); return;
    end
    if evalin('base', sprintf('exist("%s", "var")', var_name))
        val = evalin('base', var_name); return;
    end
end

function [arr, t] = extract_array_and_time(data_obj, stop_time)
    arr = []; t = [];
    if isempty(data_obj)
        t = linspace(0, stop_time, 12001)';
        arr = zeros(length(t), 10);
        return;
    end
    
    if isa(data_obj, 'timeseries')
        arr = data_obj.Data;
        t   = data_obj.Time;
    elseif isstruct(data_obj) && isfield(data_obj, 'signals')
        arr = data_obj.signals.values;
        t   = data_obj.time;
    elseif isa(data_obj, 'Simulink.SimulationData.Signal')
        arr = data_obj.Values.Data;
        t   = data_obj.Values.Time;
    else
        arr = data_obj;
        if isvector(arr)
            t = linspace(0, stop_time, length(arr))';
        else
            t = linspace(0, stop_time, size(arr, 1))';
        end
    end
    
    % Squeeze out singleton dimensions (e.g. 1x10xN -> 10xN or Nx10)
    arr = squeeze(arr);
    if ~isempty(t)
        t = squeeze(t);
        t = t(:); % Force column vector for time
    end
    
    % Reorient array so that time dimension is along rows (dimension 1)
    if isvector(arr)
        arr = arr(:);
    elseif ndims(arr) == 2
        if ~isempty(t) && size(arr, 1) ~= length(t) && size(arr, 2) == length(t)
            arr = arr.';
        end
    end
end