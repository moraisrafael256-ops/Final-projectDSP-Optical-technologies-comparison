%% Task 4.2 — PAM2 & PAM4 IM-DD with 4th-Order Bessel RX Filter (Slide 17)
% Compares bandwidth-limited IM-DD receiver (4th-order Bessel, f_3dB = 0.75*SR,
% downsample 8->1, Average Power Scaling) against Task 4.1 (Ideal NRZ RX) across
% SR = 50, 100, and 200 Gbaud, and quantifies sensitivity penalty at BER = 1e-3.

clear; clc; close all;
addpath('blocks');

%% 1. User Settings (Slide 17 + Lecturer Guidelines)
mod_list   = {'PAM2', 'PAM4'};
SR_list    = [50e9, 100e9, 200e9];   % 50, 100, 200 Gbaud
P_rx_dBm   = -20 : 0.5 : 0;          % 0.5 dB step for accurate sensitivity interpolation
N_symb     = 1e5;                    % Symbols per Monte Carlo block
min_errors = 100;                    % Adaptive stop target (~10% accuracy)
max_blocks = 15;                     % Cap at 1.5e6 symbols for error-free powers
target_ber = 1e-3;                   % Reference BER for sensitivity penalty

%% 2. Sweep Both Task 4.1 (NRZ Baseline) and Task 4.2 (4th-Order Bessel)
for m = 1:length(mod_list)
    mod_type   = mod_list{m};
    ber_41     = zeros(length(SR_list), length(P_rx_dBm));
    ber_42     = zeros(length(SR_list), length(P_rx_dBm));
    sens_41    = zeros(length(SR_list), 1);
    sens_42    = zeros(length(SR_list), 1);

    fprintf('==============================================================\n');
    fprintf('Task 4.2 vs. Task 4.1 — %s (f_3dB = 0.75*SR 4th-Order Bessel)\n', mod_type);
    fprintf('==============================================================\n');

    for r = 1:length(SR_list)
        % Task 4.1 config (Ideal NRZ RX, RX_BW = 1.0*SR)
        cfg41                = get_system_config(mod_type, N_symb, 'dac_adc', false, false, false, 'nrz');
        cfg41.SR             = SR_list(r);
        cfg41.rx_bw_factor   = 1.0;
        cfg41.rx_filter_type = 'nrz';

        % Task 4.2 config (4th-order Bessel RX, f_3dB = 0.75*SR)
        cfg42                = get_system_config(mod_type, N_symb, 'dac_adc', false, false, false, 'nrz');
        cfg42.SR             = SR_list(r);
        cfg42.rx_bw_factor   = 0.75;
        cfg42.rx_filter_type = 'bessel';

        fprintf('  Simulating S_R = %3.0f Gbaud...\n', SR_list(r) / 1e9);

        for p = 1:length(P_rx_dBm)
            ber_41(r, p) = run_adaptive_imdd(cfg41, P_rx_dBm(p), min_errors, max_blocks);
            ber_42(r, p) = run_adaptive_imdd(cfg42, P_rx_dBm(p), min_errors, max_blocks);
        end

        % Quantify receiver sensitivity & penalty at BER = 1e-3
        sens_41(r) = calc_rx_sensitivity(P_rx_dBm, ber_41(r, :), target_ber);
        sens_42(r) = calc_rx_sensitivity(P_rx_dBm, ber_42(r, :), target_ber);
    end

    % Print Sensitivity & Penalty Summary Table
    penalty_dB = sens_42 - sens_41;
    T_sens = table((SR_list(:) / 1e9), sens_41, sens_42, penalty_dB, ...
        'VariableNames', {'SR_Gbaud', 'Sens_Task4_1_dBm', 'Sens_Task4_2_dBm', 'Penalty_dB'});
    fprintf('\n--- %s Receiver Sensitivity at BER = %.0e ---\n', mod_type, target_ber);
    disp(T_sens);

    % Plot Task 4.2 (solid) overlaid against Task 4.1 (dashed)
    plot_imdd_ber(P_rx_dBm, ber_42, SR_list, mod_type, ...
        'Task 4.2 (4th-Order Bessel 0.75 S_R) vs. Task 4.1', ber_41, 'Task 4.1 NRZ');
end

fprintf('\nTask 4.2 comparison complete.\n');

%% Local Helper: Adaptive Error-Counting Monte Carlo Loop
function ber_avg = run_adaptive_imdd(cfg, P_rx_dBm, min_errors, max_blocks)
    total_errs = 0;
    total_bits = 0;
    valid_bits = (cfg.N_symb - 100) * cfg.k;  % Matches guard = 50 on each end
    for blk = 1:max_blocks
        ber_blk    = imdd_system(cfg, P_rx_dBm);
        total_errs = total_errs + round(ber_blk * valid_bits);
        total_bits = total_bits + valid_bits;
        if total_errs >= min_errors
            break;
        end
    end
    ber_avg = total_errs / total_bits;
end
