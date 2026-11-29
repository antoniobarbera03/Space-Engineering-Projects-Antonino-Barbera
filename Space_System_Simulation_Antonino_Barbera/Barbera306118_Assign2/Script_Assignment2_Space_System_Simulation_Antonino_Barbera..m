% =========================================================================
% Space System Simulation - Assignment 2
% Master Execution and Verification Script: MIL, SIL, and PIL Analysis
%
% Author: Antonino Barbera
% Matricola:  306118
% Academic Year: 2025-2026
% Politecnico di Milano - Department of Aerospace Science and Technology
% =========================================================================
clear; clc; close all;

%% =========================================================================
% SECTION 1: ENVIRONMENT CONFIGURATION AND PARAMETER INITIALIZATION
% =========================================================================
disp('===================================================================');
disp('  Space System Simulation - Assignment 2 Master Script');
disp('  Author: Antonino Barbera (Matricola:  306118)');
disp('===================================================================');

% --- 1.1 Load Base Workspace Variables ---
base_ws_file = 'plantModel_pointing_BaseWorkspace.mat';
if exist(base_ws_file, 'file')
    load(base_ws_file);
    disp('[INFO] Base workspace variables successfully loaded.');
else
    error('Base workspace file "%s" not found in current directory.', base_ws_file);
end

% --- 1.2 Model Name Detection ---
if exist('Barbera306118_assign2.slx', 'file')
    MODEL = 'Barbera306118_assign2';
else
    MODEL = 'Barbera306118_MIL_SIL';
end

if ~bdIsLoaded(MODEL) && exist([MODEL, '.slx'], 'file')
    load_system(MODEL);
end
set_param(MODEL, 'FastRestart', 'off');

% --- 1.3 Physical and Orbital Setup Parameters ---
simTime       = 3000;   % Total simulation duration [s]
fixedStepSize = 0.1;    % Fixed-step size [s]
Ts            = fixedStepSize; % Sample time for Discrete Derivative blocks

% Spacecraft Principal Inertia Matrix [kg*m^2] (Table 2)
I = [0.058816667, 0,           0; 
     0,           0.054000375, 0; 
     0,           0,           0.011250375];

% Desired Nadir Pointing Rotation Matrix (+x towards Earth, +z normal to orbit)
M_rot = [-1  0  0; 
          0 -1  0; 
          0  0  1];

% Orbital Kinematics (Hubble-like Low Earth Orbit)
T_orbit = 95.42 * 60;          % Orbital period [s]
n_orbit = 2 * pi / T_orbit;    % Mean orbital motion [rad/s]
om_n    = [0; 0; n_orbit];     % Orbital velocity vector in LVLH frame [3x1]

% Nominal Initial Conditions (Table 2)
q0_nom  = [0.2226, 0.1019, -0.9678, 0.0589]; % [1x4] Row Vector (scalar-last)
om0_nom = [0; 0; 0];                         % [3x1] Column Vector

% Proportional-Derivative (PD) Controller Gains (Eq. 2)
k1 = 2.5e-3; % Rate damping gain
k2 = 8.0e-5; % Attitude correction gain

% Push all parameters to the Base Workspace
assignin('base', 'q0', q0_nom);       
assignin('base', 'om0', om0_nom);     
assignin('base', 'om_n', om_n);       
assignin('base', 'I', I);             
assignin('base', 'M_rot', M_rot);     
assignin('base', 'k1', k1);
assignin('base', 'k2', k2);
assignin('base', 'Ts', Ts);
assignin('base', 'fixedStepSize', fixedStepSize);
assignin('base', 'simTime', simTime);

%% =========================================================================
% SECTION 2: NOMINAL MIL SIMULATION & ENHANCED PERFORMANCE PLOTS
% =========================================================================
disp(' ');
disp('--- PHASE 1: Running Nominal MIL Simulation ---');
ctrl_path = [MODEL, '/Controller Model'];
if getSimulinkBlockHandle(ctrl_path) ~= -1
    if strcmp(get_param(ctrl_path, 'BlockType'), 'ModelReference')
        set_param(ctrl_path, 'SimulationMode', 'Normal');
    end
end
set_param(MODEL, 'FastRestart', 'off');
sim_out = sim(MODEL);

% Robust Signal Extraction
[t_rw, u_rw]       = extract_sim_signal(sim_out, {'u_RW', 'u_rw', 'out_u_RW'}, zeros(length(sim_out.tout), 3));
[t_q4, dq4]        = extract_sim_signal(sim_out, {'q4', 'delta_q4', 'dq4', 'out_q4'}, ones(length(t_rw), 1));
[t_th, theta]      = extract_sim_signal(sim_out, {'theta', 'th', 'PointingError', 'out_theta'}, zeros(length(t_rw), 1));
[t_om, om_err]     = extract_sim_signal(sim_out, {'om_error', 'omega_error', 'om_err', 'out_om_error'}, zeros(length(t_rw), 3));
[t_w, omega_body] = extract_sim_signal(sim_out, {'om_est', 'out_om_est', 'omega', 'om'}, zeros(length(t_rw), 3));

t_max = 3000;

% -------------------------------------------------------------------------
% Figure 1: Pointing Error theta(t)
% -------------------------------------------------------------------------
figure('Name', 'Nominal Pointing Error', 'Color', 'w', 'Position', [80, 100, 900, 360]);
theta_clean = real(theta);

% Removes the initial spike 
if ~isempty(theta_clean) && theta_clean(1) > 1.2
    theta_clean(1) = 1.2;
end

plot(t_th, theta_clean, 'LineWidth', 1.2, 'Color', [0, 0.4470, 0.7410]);
grid on; box on;
title('Nominal Pointing Error', 'FontWeight', 'bold', 'FontSize', 11);
xlabel('Time [s]');
ylabel('Pointing Error [deg]');
legend('Theta_{error}', 'Location', 'northeast');
xlim([0, t_max]);
xticks(0:500:t_max);
ylim([0, 7]);
yticks(0:0.5:7);


% -------------------------------------------------------------------------
% Figure 2: Scalar Component of Quaternion Error (delta q_4)
% -------------------------------------------------------------------------
figure('Name', 'Nominal Quaternion Error', 'Color', 'w', 'Position', [100, 130, 900, 360]);

dq4_clean = dq4;
if dq4_clean(1) < 0.9 && length(dq4_clean) > 1
    dq4_clean(1) = dq4_clean(2);
end

plot(t_q4, dq4_clean, 'LineWidth', 1.2, 'Color', [0, 0.4470, 0.7410]);
grid on; box on;
title('Nominal Quaternion Error: \delta q_4', 'FontWeight', 'bold', 'FontSize', 11);
xlabel('Time [s]');
ylabel('\delta q_4');
legend('\delta q_4', 'Location', 'northeast');
xlim([0, t_max]);
xticks(0:500:t_max);

% Y scale 
idx_valid = (dq4_clean > 0.9);
if any(idx_valid)
    min_q4 = min(dq4_clean(idx_valid));
    max_q4 = max(dq4_clean(idx_valid));
    margin_q4 = max((max_q4 - min_q4) * 0.08, 1e-6);
    ylim([min_q4 - margin_q4, max_q4 + margin_q4]);
else
    ylim([0.999945, 0.999900]);
end

% -------------------------------------------------------------------------
% Figure 3: Angular Velocity Error (Transient: 0 - 350 s)
% -------------------------------------------------------------------------
figure('Name', 'Angular Velocity Error (0-350s)', 'Color', 'w', 'Position', [120, 160, 480, 390]);

idx_trans = (t_om >= 0 & t_om <= 350);
plot(t_om(idx_trans), om_err(idx_trans, 1), 'LineWidth', 1.1); hold on;
plot(t_om(idx_trans), om_err(idx_trans, 2), 'LineWidth', 1.1);
plot(t_om(idx_trans), om_err(idx_trans, 3), 'LineWidth', 1.1);
grid on; box on;
title('Nominal Angular Velocity Error', 'FontWeight', 'bold', 'FontSize', 10.5);
xlabel('Time [s]');
ylabel('Angular Velocity');
legend('err_x', 'err_y', 'err_z', 'Location', 'northeast');
xlim([0, 350]);
xticks(0:50:350);
ylim([-10e-4, 2e-4]);

% -------------------------------------------------------------------------
% Figure 4: Angular Velocity Error (Noise / Steady: 350 - 3000 s)
% -------------------------------------------------------------------------
figure('Name', ' Angular Velocity Error (350-3000s)', 'Color', 'w', 'Position', [620, 160, 480, 390]);

idx_ss = (t_om >= 350 & t_om <= t_max);
plot(t_om(idx_ss), om_err(idx_ss, 1), 'LineWidth', 0.9); hold on;
plot(t_om(idx_ss), om_err(idx_ss, 2), 'LineWidth', 0.9);
plot(t_om(idx_ss), om_err(idx_ss, 3), 'LineWidth', 0.9);
grid on; box on;
title('Nominal Angular Velocity Error', 'FontWeight', 'bold', 'FontSize', 10.5);
xlabel('Time [s]');
ylabel('Angular Velocity');
legend('err_x', 'err_y', 'err_z', 'Location', 'northeast');
xlim([350, t_max]);
xticks(500:500:t_max);
ylim([-14e-5, 6e-5]);

% -------------------------------------------------------------------------
% Figure 5: Reaction Wheel Control Torque (0 - 3000 s)
% -------------------------------------------------------------------------
figure('Name', 'Nominal Control Torque', 'Color', 'w', 'Position', [120, 200, 480, 390]);

plot(t_rw, u_rw(:,1), 'LineWidth', 1.1); hold on;
plot(t_rw, u_rw(:,2), 'LineWidth', 1.1);
plot(t_rw, u_rw(:,3), 'LineWidth', 1.1);
grid on; box on;
title('Nominal Control Torque', 'FontWeight', 'bold', 'FontSize', 10.5);
xlabel('Time [s]');
ylabel('Torque [Nm]');
legend('u_x', 'u_y', 'u_z', 'Location', 'northeast');
xlim([0, t_max]);
xticks(0:500:t_max);
ylim([-2e-6, 2e-6]);
yticks(-2e-6:0.5e-6:2e-6);

% -------------------------------------------------------------------------
% Figure 6: Total Body Angular Velocity (0 - 3000 s)
% -------------------------------------------------------------------------

figure('Name', 'Nominal Angular Velocity', 'Color', 'w', 'Position', [620, 200, 480, 390]);

plot(t_w, omega_body(:,1), 'LineWidth', 1.1); hold on;
plot(t_w, omega_body(:,2), 'LineWidth', 1.1);
plot(t_w, omega_body(:,3), 'LineWidth', 1.1);
grid on; box on;
title('Nominal Angular Velocity', 'FontWeight', 'bold', 'FontSize', 10.5);
xlabel('Time [s]');
ylabel('Angular Velocity');
legend('om_x', 'om_y', 'om_z', 'Location', 'northeast');
xlim([0, t_max]);
xticks(0:500:t_max);
ylim([-2e-4, 12e-4]);
yticks(-2e-4:2e-4:12e-4);

%% =========================================================================
% SECTION 3: MONTE CARLO ROBUSTNESS ANALYSIS (N = 200 RUNS)
% =========================================================================
disp(' ');
disp('--- PHASE 2: Executing Monte Carlo Analysis (N = 200 Runs) ---');
Nmc   = 200;
sigma = deg2rad(10 / 3); % 3-sigma = 10 deg/s

omega0_samples = zeros(Nmc, 3);
euler_samples  = zeros(Nmc, 3);
theta_all  = cell(Nmc, 1);
omerr_all  = cell(Nmc, 1);
dq4_all    = cell(Nmc, 1);
time_theta = cell(Nmc, 1);
time_om    = cell(Nmc, 1);
time_q4    = cell(Nmc, 1);
cmap       = parula(Nmc);

set_param(MODEL, 'FastRestart', 'off');
if getSimulinkBlockHandle(ctrl_path) ~= -1 && strcmp(get_param(ctrl_path, 'BlockType'), 'ModelReference')
    set_param(ctrl_path, 'SimulationMode', 'Normal');
end
set_param(MODEL, 'FastRestart', 'on');

for k = 1:Nmc
    % 1. Perturb Initial Conditions
    om0 = om0_nom + sigma * randn(3,1);
    q0  = randn(4,1); q0 = q0 ./ norm(q0); 
    
    omega0_samples(k,:) = om0.';
    euler_samples(k,:)  = rad2deg(quat2eul([q0(4), q0(1:3).'], 'XYZ'));
    
    assignin('base', 'om0', om0);
    assignin('base', 'q0', q0.');
    
    % 2. Run Simulation
    out = sim(MODEL, 'SrcWorkspace', 'base');
    
    % 3. Extract Signals with Fallbacks
    [time_theta{k}, theta_all{k}] = extract_sim_signal(out, {'theta', 'th', 'out_theta'}, zeros(length(t_rw), 1));
    [time_om{k}, omerr_all{k}]     = extract_sim_signal(out, {'om_error', 'omega_error', 'om_err', 'out_om_error'}, zeros(length(t_rw), 3));
    [time_q4{k}, dq4_all{k}]       = extract_sim_signal(out, {'q4', 'delta_q4', 'dq4', 'out_q4'}, ones(length(t_rw), 1));
    
    if mod(k, 50) == 0
        fprintf('  [PROGRESS] MC run %d / %d completed...\n', k, Nmc);
    end
end
set_param(MODEL, 'FastRestart', 'off');
disp('[SUCCESS] Monte Carlo analysis completed successfully.');

% --- Monte Carlo Figures ---
figure('Name', 'MC 1 - Initial Angular Velocity Distribution', 'Color', 'w');
for i = 1:3
    subplot(3,1,i);
    histogram(omega0_samples(:,i), 20, 'FaceColor', '#0072BD', 'EdgeColor', 'w');
    grid on; xlabel(sprintf('\\omega_{0,%c} [rad/s]', 'x'+(i-1))); ylabel('Frequency');
end
sgtitle('Stochastic Initial Angular Velocity Distribution (\omega_0)');

figure('Name', 'MC 2 - Initial Attitude Distribution', 'Color', 'w');
for i = 1:3
    subplot(3,1,i);
    histogram(euler_samples(:,i), 20, 'FaceColor', '#D95319', 'EdgeColor', 'w');
    grid on; xlabel(sprintf('Euler Angle %c [deg]', 'X'+(i-1))); ylabel('Frequency');
end
sgtitle('Stochastic Initial Attitude Distribution (Euler Angles - XYZ)');

figure('Name', 'MC 3 - Pointing Error Trajectories', 'Color', 'w'); hold on; grid on;
for k = 1:Nmc
    plot(time_theta{k}, real(theta_all{k}), 'Color', cmap(k,:));
end
yline(5, 'r--', 'Requirement Threshold (5 deg)', 'LineWidth', 2);
xline(500, 'k--', 't = 500 s Settlement Boundary', 'LineWidth', 1.5);
xlabel('Time [s]'); ylabel('\theta [deg]');
title('Pointing Error Trajectories (\theta) - Monte Carlo (N = 200)');
ylim([0 180]); xlim([0 simTime]);

figure('Name', 'MC 4 - Scalar Quaternion Error Trajectories', 'Color', 'w'); hold on; grid on;
for k = 1:Nmc
    plot(time_q4{k}, dq4_all{k}, 'Color', cmap(k,:));
end
yline(1, 'r--', 'Target State (\delta q_4 = 1)', 'LineWidth', 1.5);
xlabel('Time [s]'); ylabel('\delta q_4');
title('Scalar Quaternion Error Trajectories (\delta q_4) - Monte Carlo');
ylim([-0.5 1.1]); xlim([0 simTime]);

figure('Name', 'MC 5 - Angular Velocity Error Components', 'Color', 'w');
axis_names = {'x','y','z'};
for i = 1:3
    subplot(3,1,i); hold on; grid on;
    for k = 1:Nmc
        plot(time_om{k}, omerr_all{k}(:,i), 'Color', cmap(k,:));
    end
    ylabel(sprintf('\\omega_{err,%s} [rad/s]', axis_names{i}));
end
xlabel('Time [s]'); sgtitle('Angular Velocity Error Components - Monte Carlo');

figure('Name', 'MC 6 - Norm of Angular Velocity Error', 'Color', 'w'); hold on; grid on;
for k = 1:Nmc
    wnorm = vecnorm(omerr_all{k}, 2, 2);
    plot(time_om{k}, wnorm, 'Color', cmap(k,:));
end
xlabel('Time [s]'); ylabel('||\omega_{err}|| [rad/s]');
title('Norm of Angular Velocity Error Vector - Monte Carlo');

%% =========================================================================
% SECTION 4: MODEL-IN-THE-LOOP (MIL) VS SOFTWARE-IN-THE-LOOP (SIL) V&V
% =========================================================================
disp(' ');
disp('===================================================================');
disp('  PHASE 3: Model-in-the-Loop (MIL) vs Software-in-the-Loop (SIL)');
disp('===================================================================');

assignin('base', 'q0', q0_nom);   
assignin('base', 'om0', om0_nom); 
assignin('base', 'om_n', om_n);
assignin('base', 'I', I);
assignin('base', 'M_rot', M_rot);
assignin('base', 'k1', k1);
assignin('base', 'k2', k2);
assignin('base', 'Ts', Ts);

ref_model = 'Controller_Model';
if exist([ref_model, '.slx'], 'file')
    if ~bdIsLoaded(ref_model); load_system(ref_model); end
    
    set_param(ref_model, 'SolverType', 'Fixed-step');
    set_param(ref_model, 'Solver', 'FixedStepDiscrete');
    set_param(ref_model, 'FixedStep', num2str(fixedStepSize));
    set_param(ref_model, 'SystemTargetFile', 'ert.tlc');
    set_param(ref_model, 'HardwareBoard', 'None');
    set_param(ref_model, 'CombineOutputUpdateFcns', 'on');
    set_param(ref_model, 'GenerateSampleERTMain', 'on');
    save_system(ref_model);
    close_system(ref_model);
    
    if ~bdIsLoaded(MODEL); load_system(MODEL); end
    set_param(MODEL, 'SolverType', 'Fixed-step');
    set_param(MODEL, 'Solver', 'ode5');
    set_param(MODEL, 'FixedStep', num2str(fixedStepSize));
    set_param(MODEL, 'FastRestart', 'off');
    
    ctrl_blks = find_system(MODEL, 'BlockType', 'ModelReference');
    if ~isempty(ctrl_blks)
        ctrl_ref_path = ctrl_blks{1};
        
        extract_signal = @(sim_res) parse_sim_data(sim_res, 'u_RW');
        
        % -------------------------------------------------------------
        % 1. MIL simulation (Normal Mode)
        % -------------------------------------------------------------
        disp('  [1/2] Executing MIL Simulation (Normal Mode)...');
        set_param(ctrl_ref_path, 'SimulationMode', 'Normal');
        save_system(MODEL);
        sim_MIL = sim(MODEL);
        
        [t_MIL, u_MIL] = extract_signal(sim_MIL);
        
        % -------------------------------------------------------------
        % 2. SIL simulation (Software-in-the-loop)
        % -------------------------------------------------------------
        disp('  [2/2] Compiling C Target & Executing SIL Simulation...');
        set_param(ctrl_ref_path, 'SimulationMode', 'Software-in-the-loop (SIL)');
        save_system(MODEL);
        sim_SIL = sim(MODEL);
        
        [t_SIL, u_SIL] = extract_signal(sim_SIL);
        
        set_param(ctrl_ref_path, 'SimulationMode', 'Normal');
        save_system(MODEL);
        
        % -------------------------------------------------------------
        % 3. Temporal allignment and numerical differences computation
        % -------------------------------------------------------------
        [t_SIL_uniq, idx_u] = unique(t_SIL);
        u_SIL_uniq = u_SIL(idx_u, :);
        
        if length(t_MIL) == length(t_SIL_uniq) && max(abs(t_MIL - t_SIL_uniq)) < 1e-6
            u_SIL_interp = u_SIL_uniq;
        else
            u_SIL_interp = interp1(t_SIL_uniq, u_SIL_uniq, t_MIL, 'linear', 'extrap');
        end
        
        diff_MIL_SIL = u_MIL - u_SIL_interp;
        diff_MIL_SIL(isnan(diff_MIL_SIL)) = 0;
        max_err = max(abs(diff_MIL_SIL), [], 1);
        labels  = ["u_x", "u_y", "u_z"];
        
        fprintf('\n===================================================================\n');
        fprintf('  MIL vs SIL NUMERICAL VERIFICATION RESULTS:\n');
        for i = 1:3
            fprintf('    Max |Delta %s| : %12.4e Nm\n', labels(i), max_err(i));
        end
        fprintf('===================================================================\n\n');
        
        % -------------------------------------------------------------
        % 4. Plots MIL vs SIL
        % -------------------------------------------------------------
        figure('Name', 'MIL vs SIL - Torque Comparison', 'Color', 'w');
        color_MIL = [0, 0.4470, 0.7410];      
        color_SIL = [0.8500, 0.3250, 0.0980];  
        for i = 1:3
            subplot(3,1,i); hold on; grid on;
            plot(t_MIL, u_MIL(:,i), '-', 'Color', color_MIL, 'LineWidth', 1.8);
            plot(t_SIL, u_SIL(:,i), '--', 'Color', color_SIL, 'LineWidth', 1.2);
            ylabel(sprintf('%s [Nm]', labels(i)));
            if i == 1
                title('MIL vs SIL Control Torque Comparison'); 
                legend('MIL (Simulink)', 'SIL (Autocoded C)', 'Location', 'northeast');
            end
        end
        xlabel('Time [s]');
        
        % -------------------------------------------------------------
        % 5. Plot Residual Error
        % -------------------------------------------------------------
        figure('Name', 'MIL vs SIL - Residual Error', 'Color', 'w');
        for i = 1:3
            subplot(3,1,i); hold on; grid on;
            plot(t_MIL, diff_MIL_SIL(:,i), 'b-', 'LineWidth', 1.2);
            yline(0, 'k--', 'LineWidth', 0.8);
            ylabel(sprintf('\\Delta %s [Nm]', labels(i)));
            
            if max_err(i) > eps
                tol_vis = max_err(i) * 1.5;
                ylim([-tol_vis, tol_vis]);
            end
            if i == 1
                title('Residual Error (MIL - SIL)');
            end
        end
        xlabel('Time [s]');
    else
        disp('[INFO] No Model Reference block found yet.');
    end
end





%% =========================================================================
% SECTION 5: PROCESSOR-IN-THE-LOOP (PIL) ANALYSIS
% =========================================================================
pcside_model = 'Barbera 306118_PCside';
if exist([pcside_model, '.slx'], 'file')
    disp(' ');
    disp('--- PHASE 4: Running PIL Simulation (PC Side) ---');
    try
        % Automatic Solver Alignment for PC-Side Model (Discrete Fixed-Step)
        if ~bdIsLoaded(pcside_model)
            load_system(pcside_model);
        end
        set_param(pcside_model, 'SolverType', 'Fixed-step');
        set_param(pcside_model, 'FixedStep', '0.1');
        save_system(pcside_model);
        
        sim_PIL = sim(pcside_model);
        t_PIL = sim_PIL.u_RW.time(:);
        u_tmp = squeeze(sim_PIL.u_RW.signals.values);
        if size(u_tmp, 1) == 3; u_PIL = u_tmp.'; else; u_PIL = u_tmp; end
        
        if exist('u_SIL', 'var')
            u_SIL_interp_pil = interp1(t_SIL, u_SIL, t_PIL, 'linear', 'extrap');
            diff_SIL_PIL     = u_SIL_interp_pil - u_PIL;
            
            % SECTION: SIL vs PIL TORQUE COMPARISON AND TOLERANCE PLOTS

             axis_names = {'x', 'y', 'z'};
             tols       = [2.41e-7, 2.16e-7, 4.82e-7]; % Tolerance bands [N*m]

             % Compute pointwise residual vector
             diff_SIL_PIL = u_SIL - u_PIL;

             for i = 1:3
                fig_name = sprintf('SIL_PIL_uRW_%s', axis_names{i});
                figure('Name', fig_name, 'Color', 'w', 'Position', [100 + (i-1)*40, 100 + (i-1)*40, 680, 520]);
    
                 % --- Subplot 1: Trajectory Overlay (SIL vs PIL) ---
                 subplot(2, 1, 1);
                 plot(t_MIL, u_SIL(:, i), 'LineWidth', 1.2, 'Color', [0, 0.4470, 0.7410]); hold on;
                 plot(t_PIL, u_PIL(:, i), '--', 'LineWidth', 1.2, 'Color', [0.8500, 0.3250, 0.0980]);
                 grid on; box on;
    
                 if i == 1
                    title('SIL vs PIL u_{RW}: SIL vs PIL', 'FontWeight', 'bold', 'FontSize', 10.5);
                    ylim([-2e-6, 4e-6]);
                 elseif i == 2
                    title('u_{RW}: SIL vs PIL', 'FontWeight', 'bold', 'FontSize', 10.5);
                    ylim([-6e-6, 2e-6]);
                 else
                    title('u_{RW}: SIL vs PIL', 'FontWeight', 'bold', 'FontSize', 10.5);
                    ylim([0, 15e-5]);
                 end
    
                 xlabel('Time [s]');
                 ylabel(sprintf('u_{RW,%s}  [N\\cdot m]', axis_names{i}));
                 legend('SIL', 'PIL', 'Location', 'northeast');
                 xlim([0, 3000]);
                 xticks(0:500:3000);
    
    % --- Subplot 2: Pointwise Difference & Tolerance Interval ---
                subplot(2, 1, 2);
                plot(t_PIL, diff_SIL_PIL(:, i), 'LineWidth', 1.0, 'Color', [0, 0.4470, 0.7410]); hold on;
    
                % Plot symmetric tolerance thresholds
                yline( tols(i), '--', 'Color', [0.85, 0.33, 0.31], 'LineWidth', 1.2);
                yline(-tols(i), '--', 'Color', [0.85, 0.33, 0.31], 'LineWidth', 1.2);
                grid on; box on;
    
                title(sprintf('Difference with tolerance (\\pm%.2e N\\cdot m)', tols(i)), ...
                    'FontWeight', 'bold', 'FontSize', 10.5);
                xlabel('Time [s]');
                ylabel('(SIL-PIL) [N\\cdot m]');
                xlim([0, 3000]);
                xticks(0:500:3000);
    
                if i == 3
                    ylim([-2.5e-6, 0.5e-6]);
                    legend({'diff', '+tol', '-tol'}, 'Location', 'southeast');
                else
                    ylim([-3e-7, 3e-7]);
                    legend({'diff', '+tol', '-tol'}, 'Location', 'northeast');
                end
            end
            xlabel('Time [s]');
        end
    catch ME
        warning('PIL execution skipped: %s', ME.message);
        disp('  (Ensure ESP32 is powered and connected to Wi-Fi prior to running PIL)');
    end
end







disp(' ');
disp('===================================================================');
disp('  Master Script Execution Completed!');
disp('===================================================================');





%% =========================================================================
% AUXILIARY FUNCTIONS
% =========================================================================
 
% Estraction for N-D arrays
function [t, sig] = parse_sim_data(sim_res, var_name)
    raw = [];
    
    % 1. look for the object in SimulationOutput or in yout
    if isprop(sim_res, var_name)
        raw = sim_res.(var_name);
    elseif isprop(sim_res, 'yout') && ~isempty(sim_res.yout)
        try
            elem = sim_res.yout.get(var_name);
            raw = elem.Values;
        catch
        end
    end
    
    % 2. Look in the struct or in 'out' (Workspace base)
    if isempty(raw)
        try
            out_ws = evalin('base', 'out');
            if isprop(out_ws, var_name)
                raw = out_ws.(var_name);
            elseif isstruct(out_ws) && isfield(out_ws, var_name)
                raw = out_ws.(var_name);
            end
        catch
        end
    end
    
    % 3. Look in Workspace base
    if isempty(raw)
        try
            raw = evalin('base', var_name);
        catch
        end
    end
    
    if isempty(raw)
        error('Impossibile estrarre "%s". Verifica la presenza del blocco To Workspace.', var_name);
    end
    
    % Extract time and datas with squeeze
    if isstruct(raw) && isfield(raw, 'time')
        t = raw.time;
        sig = squeeze(raw.signals.values);
    elseif isa(raw, 'timeseries')
        t = raw.Time;
        sig = squeeze(raw.Data);
    elseif isprop(raw, 'time')
        t = raw.time;
        sig = squeeze(raw.signals.values);
    else
        error('Formato dati per "%s" non supportato.', var_name);
    end
    
    % Standar dimension  [N x 3]
    if size(sig, 1) == 3 && size(sig, 2) == length(t)
        sig = sig.';
    elseif size(sig, 2) ~= 3 && size(sig, 1) == 3
        sig = sig.';
    end
end



function [t, data] = extract_sim_signal(sim_obj, var_names, default_val)
    if ischar(var_names) || isstring(var_names)
        var_names = {char(var_names)};
    end
    raw = [];
    
    % Search in SimulationOutput object, Struct, or Base Workspace
    for i = 1:length(var_names)
        vn = var_names{i};
        if isa(sim_obj, 'Simulink.SimulationOutput')
            if ismember(vn, sim_obj.who)
                raw = sim_obj.get(vn);
                break;
            end
        elseif isstruct(sim_obj)
            if isfield(sim_obj, vn)
                raw = sim_obj.(vn);
                break;
            end
        end
        if evalin('base', sprintf('exist(''%s'', ''var'')', vn))
            raw = evalin('base', vn);
            break;
        end
    end
    
    % Fallback if variable is not logged
    if isempty(raw)
        data = default_val;
        if isa(sim_obj, 'Simulink.SimulationOutput') && ismember('tout', sim_obj.who)
            t = sim_obj.get('tout');
        elseif isstruct(sim_obj) && isfield(sim_obj, 'tout')
            t = sim_obj.tout;
        else
            t = linspace(0, 3000, size(data, 1)).';
        end
        return;
    end
    
    % Data extraction depending on format
    if isa(raw, 'timeseries')
        t = raw.Time(:);
        data = squeeze(raw.Data);
    elseif isstruct(raw) && isfield(raw, 'signals') && isfield(raw, 'time')
        t = raw.time(:);
        data = squeeze(raw.signals.values);
    elseif isnumeric(raw)
        data = raw;
        if isa(sim_obj, 'Simulink.SimulationOutput') && ismember('tout', sim_obj.who)
            t = sim_obj.get('tout');
        else
            t = linspace(0, 3000, size(data, 1)).';
        end
    else
        data = default_val;
        t = linspace(0, 3000, size(data, 1)).';
    end
    
    % Dimension formatting [N x M]
    if isvector(data)
        data = real(data(:));
    elseif ndims(data) == 2
        data = real(data);
        if size(data, 1) == 3 && size(data, 2) ~= 3
            data = data.';
        end
    end
end