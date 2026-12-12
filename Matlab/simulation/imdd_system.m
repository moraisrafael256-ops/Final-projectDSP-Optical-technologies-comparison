function [ber, ser, r_k_norm, S_k_valid] = imdd_system(cfg, P_rx_dBm)
% IMDD_SYSTEM Modular IM-DD communication chain for PAM2 / PAM4 (Tasks 4.1 & 4.2).
%
% Signal chain:
%   Bits -> Gray PAM2/PAM4 -> Unipolar Intensity -> Upsample(2) -> NRZ -> DAC(4,1)
%        -> Optical Power Scaling (P_RX dBm, E = sqrt(P_opt)) -> [Task 4.3 Fiber hook]
%        -> Photodetector (i = R*|r|^2) -> White Thermal Noise i_th(t) @ 8 SPS
%        -> Receiver Filter:
%             * 'nrz'    (Task 4.1): ADC(2,8) -> NRZ Matched Filter -> Downsample(2->1)
%             * 'bessel' (Task 4.2): 4th-Order Bessel (f_3dB=0.75*SR) -> Downsample(8->1)
%        -> Guard Trim -> Average Power Normalization -> Fixed Decision -> Demod -> BER/SER

    % 1. Bit stream source & bipolar Gray-coded PAM symbols ({-1,+1} or {-3,-1,+1,+3})
    tx_bits = generate_bits(cfg.N_bits);
    S_k     = modulate_bits(tx_bits, cfg.mod_type);

    % 2. Shift bipolar symbols to non-negative unipolar optical intensity levels
    if strcmpi(cfg.mod_type, 'PAM2')
        u_k = (S_k + 1) / 2;
    elseif strcmpi(cfg.mod_type, 'PAM4')
        u_k = (S_k + 3) / 2;
    else
        error('imdd_system supports only PAM2 and PAM4 (got %s).', cfg.mod_type);
    end

    % 3. Transmitter: Upsample (1 -> 2 SPS) -> NRZ Filter -> DAC (2 -> 8 SPS)
    x_up2   = tx_upsample(u_k, cfg.sps_tx);
    h_nrz   = design_pulse_filter(cfg);       % Unit-energy NRZ at SPS = 2
    s_tx2   = pulse_filter(x_up2, h_nrz);
    s_t     = dac_resample(s_tx2, cfg.sps_tx, cfg.sps_ch);

    % 4. Optical Intensity Modulation: scale average optical power to P_rx_dBm
    r_opt   = imdd_optical_modulator(s_t, P_rx_dBm);

    % (Task 4.3 hook: optical fiber propagation before photodetector goes here)

    % 5. Direct Detection Photodetector: i(t) = R * |r(t)|^2  (R = 0.8 A/W)
    i_t     = photodetector(r_opt, cfg.R);

    % 6. White Thermal Noise Current @ F_samp = 8 * SR
    %    Physical one-sided thermal PSD = PSD_T^2 over Nyquist BW = F_samp / 2 = 4*SR.
    %    Writing osr_noise = (F_samp / 2) / RX_BW keeps sigma_samp = PSD_T*sqrt(F_samp/2)
    %    identical in both Task 4.1 and Task 4.2, so each RX filter (NRZ vs. Bessel)
    %    sets its own true noise-equivalent bandwidth without double-filtering.
    F_samp    = cfg.sps_ch * cfg.SR;
    RX_BW     = cfg.rx_bw_factor * cfg.SR;
    osr_noise = (F_samp / 2) / RX_BW;
    r_elec    = add_thermal_noise(i_t, cfg.PSD_T, RX_BW, osr_noise);

    % 7. Receiver Filtering & Symbol-Rate Downsampling
    rx_type = 'nrz';
    if isfield(cfg, 'rx_filter_type') && ~isempty(cfg.rx_filter_type)
        rx_type = lower(strtrim(cfg.rx_filter_type));
    end

    if strcmp(rx_type, 'bessel')
        % Task 4.2 (Slide 17): 4th-order Bessel filter at 8 SPS -> Downsample 8 -> 1
        [y_bessel, ~, tau_samp] = bessel_rx_filter(r_elec, F_samp, RX_BW);

        % Align sampling instant to the center of the open NRZ eye plus Bessel
        % group delay: TX NRZ pulse center is (sps_ch - 1)/2 = 3.5 samples.
        sample_offset = round((cfg.sps_ch - 1) / 2 + tau_samp);
        idx           = sample_offset + 1 + (0 : cfg.N_symb - 1) * cfg.sps_ch;
        r_k           = y_bessel(idx);
    else
        % Task 4.1 (Slide 16): ADC (8 -> 2) -> NRZ Matched Filter -> Downsample (2 -> 1)
        r_rx2 = adc_resample(r_elec, cfg.sps_tx, cfg.sps_ch);
        y_rx2 = pulse_filter(r_rx2, h_nrz);
        r_k   = rx_downsample(y_rx2, cfg.sps_tx, h_nrz);
    end

    % 8. Trim edge symbols affected by resample() / FFT circular transients
    guard      = 50;
    r_k_valid  = r_k(guard + 1 : end - guard);
    S_k_valid  = S_k(guard + 1 : end - guard);
    tx_b_valid = tx_bits(guard * cfg.k + 1 : end - guard * cfg.k);

    % 9. RX Amplitude Normalization (Average Power Scaling before decision)
    %    Locks nominal symbol levels to {-1,+1} (PAM2) or {-3,-1,+1,+3} (PAM4).
    r_k_norm   = normalize_rx_amplitude(r_k_valid, cfg.mod_type);

    % 10. Fixed-threshold decision, inverse Gray demapping, and BER/SER
    S_hat      = decide_symbols(r_k_norm, cfg.mod_type);
    rx_bits    = demodulate_symbols(S_hat, cfg.mod_type);
    [ber, ser] = calc_ber_ser(tx_b_valid, rx_bits, S_k_valid, S_hat);
end
