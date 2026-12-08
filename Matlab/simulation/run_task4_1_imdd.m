%% Task 4.1 — PAM2 & PAM4 IM-DD Systems (Ideal Receiver Bandwidth, Slide 16)
% Evaluates BER vs. received optical power P_RX (-20 to 0 dBm) for PAM2 and PAM4
% across SR = 50, 100, and 200 Gbaud with:
%   - Square-law direct detection: i(t) = R * |r(t)|^2, R = 0.8 A/W
%   - Thermal noise: PSD_T = 15 pA/sqrt(Hz), RX_BW = SR
%   - Average Power Scaling before the fixed-threshold decision block

clear; clc; close all;
addpath('blocks');

%% 1. User Settings (Slide 16 + Lecturer Guidelines)
mod_list = {'PAM2', 'PAM4'};
SR_list  = [50e9, 100e9, 200e9];   % 50, 100, 200 Gbaud
P_rx_dBm = -20 : 1 : 0;            % Optical average received power [dBm]
N_symb   = 2e6;                    % Increase to 1e6 for smoother BER < 1e-4 tails

%% 2. Run Sweep for Each Modulation Format and Baud Rate
for m = 1:length(mod_list)
    mod_type   = mod_list{m};
    ber_matrix = zeros(length(SR_list), length(P_rx_dBm));

    fprintf('=== Task 4.1 IM-DD: %s (NRZ, Ideal RX BW = SR) ===\n', mod_type);

    for r = 1:length(SR_list)
        cfg              = get_system_config(mod_type, N_symb, 'dac_adc', false, false, false, 'nrz');
        cfg.SR           = SR_list(r);
        cfg.F_samp       = cfg.sps_ch * cfg.SR;
        cfg.rx_bw_factor = 1.0;    % Task 4.1: RX_BW = symbol rate

        sigma_T = cfg.PSD_T * sqrt(cfg.rx_bw_factor * cfg.SR);
        fprintf('  Simulating S_R = %3.0f Gbaud (sigma_T = %.2f uA)...\n', ...
            cfg.SR / 1e9, sigma_T * 1e6);

        for p = 1:length(P_rx_dBm)
            ber_matrix(r, p) = imdd_system(cfg, P_rx_dBm(p));
        end
    end

    % Plot BER vs. P_RX [dBm] for 50, 100, and 200 Gbaud
    plot_imdd_ber(P_rx_dBm, ber_matrix, SR_list, mod_type, ...
        'Task 4.1 IM-DD (Ideal RX BW = S_R)');
end

fprintf('\nTask 4.1 IM-DD sweep complete.\n');
