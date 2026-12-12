function [y, H_bessel, tau_samp] = bessel_rx_filter(x, F_samp, f_3dB)
% BESSEL_RX_FILTER 4th-order Bessel low-pass receiver filter (Task 4.2, Slide 17).
%
% WHY FREQUENCY-DOMAIN BESSEL POLYNOMIAL:
%   - MATLAB's besself(4, Wo) normalizes Wo to flat group delay, NOT the -3 dB
%     cutoff frequency. Evaluating the exact 4th-order reverse Bessel polynomial
%     B4(s) = s^4 + 10*s^3 + 45*s^2 + 105*s + 105 scaled by Omega_3dB = 2.1139176749
%     guarantees |H(j*2*pi*f_3dB)| = -3.0103 dB (exact -3 dB) with zero bilinear
%     frequency-warping error and exact causal Bessel group delay.
%
% Inputs:
%   x        - Input electrical signal at SPS = 8 (after photodetector + thermal noise)
%   F_samp   - Sampling frequency [Hz] (= 8 * SR)
%   f_3dB    - Desired -3 dB cutoff frequency [Hz] (Task 4.2: 0.75 * SR)
%
% Outputs:
%   y        - Filtered real-valued electrical signal at SPS = 8
%   H_bessel - Complex frequency response evaluated on fftshift-aligned grid
%   tau_samp - DC group delay in samples at F_samp (used to align 8 -> 1 sampling)

    % Exact normalized angular frequency where |H4(j*Omega_3dB)| = 1/sqrt(2)
    Omega_3dB = 2.1139176749;

    % Build fftshift-aligned frequency vector at F_samp (8 * SR)
    f = generate_freq_vector(length(x), F_samp);

    % Normalized Laplace variable s = j * Omega_3dB * (f / f_3dB)
    s        = 1j * Omega_3dB * (f / f_3dB);
    H_bessel = 105 ./ (s.^4 + 10*s.^3 + 45*s.^2 + 105*s + 105);

    % Apply causal 4th-order Bessel filter in the frequency domain
    X  = fftshift(fft(x));
    y  = real(ifft(ifftshift(X .* H_bessel)));

    % DC group delay of H4(s): tau_g = Omega_3dB / (2 * pi * f_3dB) [seconds]
    tau_g    = Omega_3dB / (2 * pi * f_3dB);
    tau_samp = tau_g * F_samp;
end
