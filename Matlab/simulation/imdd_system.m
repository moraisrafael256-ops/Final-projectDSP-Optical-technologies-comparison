function [ber, ser, r_k_norm, S_k] = imdd_system(cfg, P_rx_dBm)
% IMDD_SYSTEM Modular IM-DD communication chain for PAM2 / PAM4 (Task 4.1, Slide 16).
%
% Signal chain (Task 4.1 — Ideal Receiver Bandwidth):
%   Bits -> Gray PAM2/PAM4 -> Shift to Unipolar Intensity -> Upsample(2) -> NRZ
%        -> DAC resample(4,1) -> Optical Power Scaling (P_RX dBm, E = sqrt(P_opt))
%        -> [Optional Fiber hook for Task 4.3]
%        -> Direct Detection Photodetector (i = R*|r|^2) -> Thermal Noise i_th(t)
%        -> ADC resample(2,8) -> RX NRZ Matched Filter -> Downsample(2->1)
%        -> Average Power Normalization -> Fixed-Threshold Decision -> Demod -> BER/SER

    % 1. Bit stream source & bipolar Gray-coded PAM symbols ({-1,+1} or {-3,-1,+1,+3})
    tx_bits = generate_bits(cfg.N_bits);
    S_k     = modulate_bits(tx_bits, cfg.mod_type);

    % 2. Shift bipolar symbols to non-negative unipolar optical intensity levels:
    %    PAM2: {-1, +1}         -> {0, 1}
    %    PAM4: {-3, -1, +1, +3} -> {0, 1, 2, 3}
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
    %    and convert to optical field envelope E(t) = sqrt(P_opt(t)).
    r_opt   = imdd_optical_modulator(s_t, P_rx_dBm);

    % (Task 4.3 hook: optical fiber propagation before photodetector goes here)

    % 5. Direct Detection Photodetector: i(t) = R * |r(t)|^2  (R = 0.8 A/W)
    i_t     = photodetector(r_opt, cfg.R);

    % 6. Thermal Noise Current: sigma_T = PSD_T * sqrt(RX_BW), RX_BW = SR
    %    Scaled by sqrt(cfg.osr) at 8 SPS to account for adc_resample(2,8) BW.
    RX_BW   = cfg.rx_bw_factor * cfg.SR;
    r_elec  = add_thermal_noise(i_t, cfg.PSD_T, RX_BW, cfg.osr);

    % 7. Receiver (Task 4.1): ADC (8 -> 2 SPS) -> NRZ Matched Filter -> Downsample (2 -> 1)
    r_rx2   = adc_resample(r_elec, cfg.sps_tx, cfg.sps_ch);
    y_rx2   = pulse_filter(r_rx2, h_nrz);
    r_k     = rx_downsample(y_rx2, cfg.sps_tx, h_nrz);

    % 8. RX Amplitude Normalization (Average Power Scaling before decision):
    %    Removes DC offset and scales AC variance to fixed nominal levels
    %    {-1, +1} (PAM2) or {-3, -1, +1, +3} (PAM4) regardless of P_rx_dBm.
    r_k_norm = normalize_rx_amplitude(r_k, cfg.mod_type);

    % 9. Fixed-threshold decision, inverse Gray demapping, and BER/SER
    S_hat   = decide_symbols(r_k_norm, cfg.mod_type);
    rx_bits = demodulate_symbols(S_hat, cfg.mod_type);
    [ber, ser] = calc_ber_ser(tx_bits, rx_bits, S_k, S_hat);
end
