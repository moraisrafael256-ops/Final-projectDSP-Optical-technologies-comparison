function [ber, ser, r_k_norm, S_k_valid, diag] = imdd_system(cfg, P_rx_dBm)
% IMDD_SYSTEM Modular IM-DD communication chain for PAM2 / PAM4 (Tasks 4.1 - 4.3).
%
% Signal chain:
%   Bits -> Gray PAM2/PAM4 -> Unipolar Intensity -> Upsample(2) -> NRZ -> DAC(4,1)
%        -> Optical Power Scaling (P_RX dBm, E = sqrt(P_opt))
%        -> [Optional Optical Fiber L1, D1 @ 8 SPS (Task 4.3)]   <-- Tap 1: r_opt
%        -> Photodetector (i = R*|r|^2)                           <-- Tap 2: i_t
%        -> White Thermal Noise i_th(t) @ 8 SPS
%        -> Receiver Filter:
%             * 'nrz'    (Task 4.1): ADC(2,8) -> NRZ Matched Filter -> Downsample(2->1)
%             * 'bessel' (Tasks 4.2/4.3): 4th-Order Bessel (0.75*SR) -> Downsample(8->1)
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

    % 5. Optional Optical Fiber Propagation @ 8 SPS (Task 4.3, Slide 18)
    %    Reuses the exact same fiber() block from Task 3.1. Because chromatic
    %    dispersion acts on the optical field E(t), square-law detection turns
    %    the quadratic phase into double-sideband spectral power fading.
    F_samp = cfg.sps_ch * cfg.SR;
    if isfield(cfg, 'enable_fiber') && cfg.enable_fiber && cfg.L1 ~= 0
        f     = generate_freq_vector(length(r_opt), F_samp);
        r_opt = fiber(r_opt, f, cfg.D1, cfg.lambda, cfg.L1);
    end

    % 6. Direct Detection Photodetector: i(t) = R * |r(t)|^2  (R = 0.8 A/W)
    i_t     = photodetector(r_opt, cfg.R);

    % 7. White Thermal Noise Current @ F_samp = 8 * SR
    RX_BW     = cfg.rx_bw_factor * cfg.SR;
    osr_noise = (F_samp / 2) / RX_BW;
    r_elec    = add_thermal_noise(i_t, cfg.PSD_T, RX_BW, osr_noise);

    % 8. Receiver Filtering & Symbol-Rate Downsampling
    rx_type = 'nrz';
    if isfield(cfg, 'rx_filter_type') && ~isempty(cfg.rx_filter_type)
        rx_type = lower(strtrim(cfg.rx_filter_type));
    end

    if strcmp(rx_type, 'bessel')
        % Tasks 4.2 & 4.3: 4th-order Bessel filter at 8 SPS -> Downsample 8 -> 1
        [y_bessel, ~, tau_samp] = bessel_rx_filter(r_elec, F_samp, RX_BW);
        sample_offset = round((cfg.sps_ch - 1) / 2 + tau_samp);
        idx           = sample_offset + 1 + (0 : cfg.N_symb - 1) * cfg.sps_ch;
        r_k           = y_bessel(idx);
    else
        % Task 4.1: ADC (8 -> 2) -> NRZ Matched Filter -> Downsample (2 -> 1)
        r_rx2 = adc_resample(r_elec, cfg.sps_tx, cfg.sps_ch);
        y_rx2 = pulse_filter(r_rx2, h_nrz);
        r_k   = rx_downsample(y_rx2, cfg.sps_tx, h_nrz);
    end

    % 9. Trim edge symbols affected by resample() / FFT circular dispersion wrap-around
    guard      = 50;
    r_k_valid  = r_k(guard + 1 : end - guard);
    S_k_valid  = S_k(guard + 1 : end - guard);
    tx_b_valid = tx_bits(guard * cfg.k + 1 : end - guard * cfg.k);

    % 10. RX Amplitude Normalization (Average Power Scaling before decision)
    r_k_norm   = normalize_rx_amplitude(r_k_valid, cfg.mod_type);

    % 11. Fixed-threshold decision, inverse Gray demapping, and BER/SER
    S_hat      = decide_symbols(r_k_norm, cfg.mod_type);
    rx_bits    = demodulate_symbols(S_hat, cfg.mod_type);
    [ber, ser] = calc_ber_ser(tx_b_valid, rx_bits, S_k_valid, S_hat);

    % Optional diagnostic taps (only allocated when caller requests 5th output)
    if nargout >= 5
        diag.r_opt  = r_opt;   % Optical signal after fiber, before photodetector
        diag.i_t    = i_t;     % Electrical signal after detection, before thermal noise
        diag.F_samp = F_samp;
    end
end
