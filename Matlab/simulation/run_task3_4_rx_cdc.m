%% Task 3.4 — Electrical CDC Implementation in RX DSP (Slide 15)
% Goal:
%   Replace the optical DCF fiber from Task 3.2 with a digital Electrical
%   Chromatic Dispersion Compensation (CDC) block inside the receiver DSP.
%   For QPSK and 16-QAM at SR = 100 Gbaud over L1 = 20 km SMF:
%     1. Fiber dispersion acts in the channel at 8 SPS (800 GHz).
%     2. AWGN is added before the receiver.
%     3. ADC downsamples 8 -> 2 SPS (200 GHz).
%     4. rx_cdc() cancels the fiber phase distortion digitally at 2 SPS.
%     5. Verify that BER vs. gamma_b (Eb/N0) matches ideal AWGN theory.

clear; clc; close all;
addpath('blocks');

%% 1. User Settings (Slide 15)
mod_list           = {'QPSK', '16QAM'};  % Formats requested on Slide 15
N_symb             = 2e5;                % Increase to 1e6 for smoother 10 dB tails
SNR_dB             = 0:1:10;             % gamma_b (Eb/N0) sweep in dB
compare_uncomp     = true;               % Overlay uncompensated 20 km fiber
plot_constellation = true;               % Show constellation before vs. after RX CDC
constellation_snr  = 15;                 % SNR [dB] for constellation snapshot

%% 2. Run Sweep for Each Modulation Format
for m = 1:length(mod_list)
    mod_type = mod_list{m};

    % Configure two comparison chains sharing the same 20 km SMF link:
    %   cfg_cdc    : SMF ON, optical DCF OFF, RX DSP electrical CDC ON
    %   cfg_uncomp : SMF ON, optical DCF OFF, RX DSP electrical CDC OFF
    cfg_cdc    = get_system_config(mod_type, N_symb, 'dac_adc', true, false, true);
    cfg_uncomp = get_system_config(mod_type, N_symb, 'dac_adc', true, false, false);

    num_snr        = length(SNR_dB);
    sim_BER_cdc    = zeros(1, num_snr);
    sim_SER_cdc    = zeros(1, num_snr);
    sim_BER_uncomp = zeros(1, num_snr);
    sim_SER_uncomp = zeros(1, num_snr);

    fprintf('Running Task 3.4 %s (SR = %.0f Gbaud, L1 = %.0f km, RX DSP CDC @ F_samp = %.0f GHz)...\n', ...
        cfg_cdc.mod_type, cfg_cdc.SR / 1e9, cfg_cdc.L1 / 1e3, (cfg_cdc.sps_tx * cfg_cdc.SR) / 1e9);

    % Sweep gamma_b (Eb/N0) point by point
    for k = 1:num_snr
        [sim_BER_cdc(k), sim_SER_cdc(k)] = comm_system(cfg_cdc, SNR_dB(k));
        if compare_uncomp
            [sim_BER_uncomp(k), sim_SER_uncomp(k)] = comm_system(cfg_uncomp, SNR_dB(k));
        end
    end

    % Compute ideal analytical AWGN BER/SER for verification
    [th_BER, th_SER] = calc_theory_ber_ser(SNR_dB, cfg_cdc.mod_type);

    % Plot BER & SER vs. gamma_b (CDC curves should sit directly on Theory)
    figure;
    semilogy(SNR_dB, sim_BER_cdc, 'bo-', 'LineWidth', 1.5, 'MarkerSize', 6); hold on;
    semilogy(SNR_dB, th_BER,      'k--', 'LineWidth', 1.5);
    leg = {'Numeric BER (RX DSP CDC)', 'Theory BER'};

    if compare_uncomp
        semilogy(SNR_dB, sim_BER_uncomp, 'rx-', 'LineWidth', 1.5, 'MarkerSize', 7);
        leg{end+1} = 'Numeric BER (Uncompensated Fiber)';
    end

    semilogy(SNR_dB, sim_SER_cdc, 'cs-', 'LineWidth', 1.5, 'MarkerSize', 6);
    semilogy(SNR_dB, th_SER,      'g--', 'LineWidth', 1.5);
    leg = [leg, {'Numeric SER (RX DSP CDC)', 'Theory SER'}];

    if compare_uncomp
        semilogy(SNR_dB, sim_SER_uncomp, 'm+-', 'LineWidth', 1.5, 'MarkerSize', 7);
        leg{end+1} = 'Numeric SER (Uncompensated Fiber)';
    end

    grid on;
    xlabel('\gamma_b (E_b / N_0) [dB]');
    ylabel('Error Rate');
    title(sprintf('%s — Task 3.4 Electrical CDC in RX DSP (L_1 = %.0f km, S_R = %.0f Gbaud)', ...
        cfg_cdc.mod_type, cfg_cdc.L1 / 1e3, cfg_cdc.SR / 1e9));
    legend(leg, 'Location', 'southwest');

    % Side-by-side constellation snapshot (20k symbols for fast, clean plotting)
    if plot_constellation && cfg_cdc.is_complex
        cfg_snap_uncomp = get_system_config(mod_type, min(N_symb, 2e4), 'dac_adc', true, false, false);
        cfg_snap_cdc    = get_system_config(mod_type, min(N_symb, 2e4), 'dac_adc', true, false, true);
        [~, ~, r_uncomp, S_uncomp] = comm_system(cfg_snap_uncomp, constellation_snr);
        [~, ~, r_cdc,    S_cdc]    = comm_system(cfg_snap_cdc,    constellation_snr);

        figure;
        subplot(1, 2, 1);
        plot(real(r_uncomp), imag(r_uncomp), 'b.', 'MarkerSize', 3); hold on;
        plot(real(S_uncomp), imag(S_uncomp), 'r*', 'MarkerSize', 8, 'LineWidth', 1.5);
        grid on; axis equal;
        xlabel('In-Phase (I)'); ylabel('Quadrature (Q)');
        title(sprintf('%s After 20 km Fiber (Uncompensated)', cfg_cdc.mod_type));

        subplot(1, 2, 2);
        plot(real(r_cdc), imag(r_cdc), 'b.', 'MarkerSize', 3); hold on;
        plot(real(S_cdc), imag(S_cdc), 'r*', 'MarkerSize', 8, 'LineWidth', 1.5);
        grid on; axis equal;
        xlabel('In-Phase (I)'); ylabel('Quadrature (Q)');
        title(sprintf('%s After RX DSP CDC (\gamma_b = %g dB)', cfg_cdc.mod_type, constellation_snr));
    end
end
