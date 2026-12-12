%% Task 4.3 — PAM2 & PAM4 IM-DD Systems with 2 km Fiber & Spectral Fading (Slide 18)
% Simulates:
%   1. BER vs. received optical power P_RX (-20 to 0 dBm) for PAM2 & PAM4 across
%      SR = 50, 100, and 200 Gbaud over L1 = 2 km fiber for:
%        - D1 = 17 ps/(nm*km)  (standard SMF @ 1550 nm -> first null at ~42.8 GHz)
%        - D1 =  1 ps/(nm*km)  (low-dispersion fiber   -> first null at ~176.6 GHz)
%      using the Task 4.2 4th-order Bessel RX filter (f_3dB = 0.75 * SR).
%   2. Optical PSD before detection (r(t)) vs. Electrical PSD after detection
%      and before thermal noise (i(t)), illustrating CD-induced spectral fading.

clear; clc; close all;
addpath('blocks');

%% 1. Slide 18 Parameters
mod_list   = {'PAM2', 'PAM4'};
SR_list    = [50e9, 100e9, 200e9];    % 50, 100, 200 Gbaud
D1_list    = [17e-6, 1e-6];           % 17 ps/(nm*km) and 1 ps/(nm*km) in [s/m^2]
L1_fiber   = 2e3;                     % Fiber length: 2 km [m]
P_rx_dBm   = -20 : 1 : 0;             % Received optical power sweep [dBm]
N_symb     = 1e5;                     % Symbols per Monte Carlo block
min_errors = 100;                     % Adaptive stop target
max_blocks = 12;                      % Cap at 1.2e6 symbols for error-free powers
target_ber = 1e-3;                    % Reference BER for sensitivity table

%% 2. Print Theoretical First Spectral Fading Null for Each D1
c = 3e8; lambda = 1550e-9;
for d = 1:length(D1_list)
    f1_GHz = sqrt(c / (2 * lambda^2 * D1_list(d) * L1_fiber)) / 1e9;
    f2_GHz = sqrt(3) * f1_GHz;
    fprintf('Fiber L1 = %.0f km, D1 = %2.0f ps/(nm*km) -> Theoretical fading nulls: f1 = %.1f GHz, f2 = %.1f GHz\n', ...
        L1_fiber / 1e3, D1_list(d) * 1e6, f1_GHz, f2_GHz);
end
fprintf('\n');

%% 3. Part A — Pre-Detection vs. Post-Detection PSD (Spectral Fading Demonstration)
% Use 200 Gbaud PAM2 at 0 dBm so multiple spectral fading notches appear clearly
% within the signal bandwidth for D1 = 17 ps/(nm*km), and contrast with D1 = 1 ps/(nm*km).
for d = 1:length(D1_list)
    cfg_psd                = get_system_config('PAM2', 1e5, 'dac_adc', true, false, false, 'nrz');
    cfg_psd.SR             = 200e9;
    cfg_psd.L1             = L1_fiber;
    cfg_psd.D1             = D1_list(d);
    cfg_psd.rx_bw_factor   = 0.75;
    cfg_psd.rx_filter_type = 'bessel';

    [~, ~, ~, ~, diag] = imdd_system(cfg_psd, 0);
    plot_imdd_psd(diag.r_opt, diag.i_t, diag.F_samp, cfg_psd);
end

%% 4. Part B — BER vs. Received Optical Power Sweep (PAM2 & PAM4, D1 = 17 & 1)
for d = 1:length(D1_list)
    D1_val    = D1_list(d);
    D1_ps_nm  = D1_val * 1e6;

    for m = 1:length(mod_list)
        mod_type   = mod_list{m};
        ber_matrix = zeros(length(SR_list), length(P_rx_dBm));
        sens_dBm   = zeros(length(SR_list), 1);

        fprintf('=== Task 4.3: %s | L1 = %.0f km, D1 = %2.0f ps/(nm*km) ===\n', ...
            mod_type, L1_fiber / 1e3, D1_ps_nm);

        for r = 1:length(SR_list)
            cfg                = get_system_config(mod_type, N_symb, 'dac_adc', true, false, false, 'nrz');
            cfg.SR             = SR_list(r);
            cfg.L1             = L1_fiber;
            cfg.D1             = D1_val;
            cfg.rx_bw_factor   = 0.75;
            cfg.rx_filter_type = 'bessel';

            fprintf('  Simulating S_R = %3.0f Gbaud...\n', cfg.SR / 1e9);
            for p = 1:length(P_rx_dBm)
                ber_matrix(r, p) = run_adaptive_imdd(cfg, P_rx_dBm(p), min_errors, max_blocks);
            end
            sens_dBm(r) = calc_rx_sensitivity(P_rx_dBm, ber_matrix(r, :), target_ber);
        end

        T_sens = table((SR_list(:) / 1e9), sens_dBm, ...
            'VariableNames', {'SR_Gbaud', 'Sensitivity_1e3_dBm'});
        disp(T_sens);

        plot_imdd_ber(P_rx_dBm, ber_matrix, SR_list, mod_type, ...
            sprintf('Task 4.3 IM-DD + Fiber (L_1=%.0f km, D_1=%.0f ps/nm-km, Bessel 0.75 S_R)', ...
            L1_fiber / 1e3, D1_ps_nm));
    end
end

fprintf('\nTask 4.3 complete.\n');

%% Local Helper: Adaptive Error-Counting Monte Carlo Loop
function ber_avg = run_adaptive_imdd(cfg, P_rx_dBm, min_errors, max_blocks)
    total_errs = 0;
    total_bits = 0;
    valid_bits = (cfg.N_symb - 100) * cfg.k;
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
