function [y, H_CDC] = rx_cdc(x, F_samp_rx, D, lambda, L)
% RX_CDC Electrical Chromatic Dispersion Compensation in RX DSP (Task 3.4, Slide 15).
%
% WHY THIS WORKS AT SPS = 2 (AFTER ADC):
%   - In the fiber (Task 3.1), the signal is sampled at SPS = 8 (F_samp = 800 GHz)
%     to emulate the continuous-time optical channel.
%   - After coherent detection and ADC downsampling (8 -> 2), the receiver DSP
%     runs at SPS = 2 (F_samp_rx = 2 * SR = 200 GHz), so its Nyquist band is
%     [-SR, +SR] = [-100 GHz, +100 GHz].
%   - Because our SSRC pulse (beta = 0.1) is strictly bandlimited to
%     +/-(1 + beta)*(SR/2) = +/-55 GHz, the entire signal spectrum sits cleanly
%     inside the +/-100 GHz Nyquist band without aliasing.
%   - Therefore, we can invert the fiber's quadratic phase distortion digitally
%     in the frequency domain at SPS = 2:
%         H_CD(w)  = exp(+1j * (beta2 / 2) * w^2 * L)   (optical fiber)
%         H_CDC(w) = exp(-1j * (beta2 / 2) * w^2 * L)   (electrical CDC)
%   - Because |H_CDC(w)| = 1 at every frequency (all-pass unitary filter), it
%     cancels dispersion WITHOUT amplifying the AWGN that was added before it.
%
% Inputs:
%   x         - Received electrical signal after ADC downsampling (at SPS = 2)
%   F_samp_rx - RX DSP sampling frequency [Hz] (= sps_tx * SR = 200 GHz at 100 Gbaud)
%   D         - Fiber dispersion parameter [s/m^2] (e.g., 17e-6 for SMF)
%   lambda    - Optical carrier wavelength [m] (e.g., 1550e-9)
%   L         - Fiber length to compensate [m] (e.g., 20e3)
%
% Outputs:
%   y         - Dispersion-compensated signal at SPS = 2 (ready for RX SSRC filter)
%   H_CDC     - Frequency-domain inverse dispersion transfer function

    % 1. Build the fftshift-aligned frequency vector at the RX DSP rate (SPS = 2).
    %    Using F_samp_rx = 2*SR (NOT 8*SR) is essential so each FFT bin maps to
    %    the true physical frequency w = 2*pi*f of the downsampled signal.
    f_rx = generate_freq_vector(length(x), F_samp_rx);

    % 2. Reuse fiber() with -D instead of +D:
    %    Since beta2 = -(D * lambda^2)/(2*pi*c), negating D flips the sign of
    %    beta2, turning H_CD = exp(+j*beta2/2*w^2*L) into H_CDC = 1/H_CD.
    %    This guarantees the exact same fft -> fftshift -> .* H -> ifftshift -> ifft
    %    convention as the forward fiber model.
    [y, ~, H_CDC] = fiber(x, f_rx, -D, lambda, L);
end
