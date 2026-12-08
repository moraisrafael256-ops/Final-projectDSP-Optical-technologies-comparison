function [ber, ser, r_k, S_k] = comm_system(cfg, SNR_dB)
% COMM_SYSTEM End-to-end modular communication chain (Tasks 1, 2.1, 3.1 - 3.4).
%
% Full signal chain:
%   Bits -> Modulate -> Upsample(2) -> TX Pulse Shape (SSRC/NRZ) -> DAC resample(4,1)
%        -> [Fiber L1, D1 @ 8 SPS] -> [Optional Optical DCF L2, D2 @ 8 SPS] -> AWGN
%        -> ADC resample(2,8) -> [Optional RX DSP Electrical CDC @ 2 SPS]
%        -> RX Matched Filter -> Trim & Downsample(2,0)
%        -> Decision -> Demodulate -> BER & SER

    % Convert Eb/N0 from dB to linear and compute noise PSD N0 = Eb / (Eb/N0)
    SNR_lin = 10^(SNR_dB / 10);
    N0      = cfg.Eb / SNR_lin;

    % 1. Bit stream source & Gray-coded symbol mapping
    tx_bits = generate_bits(cfg.N_bits);
    S_k     = modulate_bits(tx_bits, cfg.mod_type);

    if strcmpi(cfg.channel_mode, 'discrete')
        % Task 1 baseline: discrete symbol-rate AWGN channel (no pulse shaping/fiber)
        r_k = add_awgn_channel(S_k, N0, cfg.is_complex, 1);
    else
        % 2. Transmitter: Upsample (1 -> 2 SPS) -> Pulse Shaping -> DAC (2 -> 8 SPS)
        x_up2   = tx_upsample(S_k, cfg.sps_tx);
        h_pulse = design_pulse_filter(cfg);
        s_tx2   = pulse_filter(x_up2, h_pulse);
        s_t     = dac_resample(s_tx2, cfg.sps_tx, cfg.sps_ch);

        % 3. Optical Channel @ 8 SPS: SMF Fiber (Task 3.1) + Optional Optical DCF (Tasks 3.2/3.3)
        %    Build the channel frequency grid dynamically from cfg.SR so baud-rate
        %    sweeps (50/100/200 Gbaud) stay automatically synchronized.
        need_freq = (cfg.enable_fiber && cfg.L1 ~= 0) || (cfg.enable_dcf && cfg.L2 ~= 0);
        if need_freq
            F_samp = cfg.sps_ch * cfg.SR;
            f      = generate_freq_vector(length(s_t), F_samp);
        end
        if cfg.enable_fiber && cfg.L1 ~= 0
            s_t = fiber(s_t, f, cfg.D1, cfg.lambda, cfg.L1);
        end
        if cfg.enable_dcf && cfg.L2 ~= 0
            % Optical DCF cancels CD in the fiber link before AWGN (Tasks 3.2/3.3)
            s_t = fiber(s_t, f, cfg.D2, cfg.lambda, cfg.L2);
        end

        % 4. AWGN Channel @ 8 SPS
        %    Noise variance is scaled by cfg.osr (= 4) to compensate for the
        %    1/4-band anti-aliasing filter inside adc_resample(r_t, 2, 8).
        r_t     = add_awgn_channel(s_t, N0, cfg.is_complex, cfg.osr);

        % 5. Receiver Front-End: ADC Downsampling (8 -> 2 SPS)
        r_rx2   = adc_resample(r_t, cfg.sps_tx, cfg.sps_ch);

        % 6. Electrical CDC in RX DSP @ 2 SPS (Task 3.4, Slide 15)
        %    Placed AFTER ADC (8 -> 2) and BEFORE the RX matched SSRC filter.
        %    Uses F_samp_rx = sps_tx * SR (= 2 * SR) to match the 2 SPS signal rate.
        if isfield(cfg, 'enable_rx_cdc') && cfg.enable_rx_cdc && cfg.L1 ~= 0
            F_samp_rx = cfg.sps_tx * cfg.SR;
            r_rx2     = rx_cdc(r_rx2, F_samp_rx, cfg.D1, cfg.lambda, cfg.L1);
        end

        % 7. Receiver Matched Filter (SSRC/NRZ) + Edge Trimming + Downsample (2 -> 1 SPS)
        y_rx2   = pulse_filter(r_rx2, h_pulse);
        r_k     = rx_downsample(y_rx2, cfg.sps_tx, h_pulse);
    end

    % 8. Hard-decision slicing & inverse Gray symbol-to-bit demapping
    S_hat   = decide_symbols(r_k, cfg.mod_type);
    rx_bits = demodulate_symbols(S_hat, cfg.mod_type);

    % 9. Numerical BER and SER calculation
    [ber, ser] = calc_ber_ser(tx_bits, rx_bits, S_k, S_hat);
end
