function [E_t, P_opt] = imdd_optical_modulator(s_t, P_rx_dBm)
% IMDD_OPTICAL_MODULATOR Convert a non-negative baseband NRZ waveform into an
% optical field envelope E(t) with exact average optical power P_rx_dBm.
%
% In Intensity Modulation / Direct Detection (IM-DD):
%   - Optical power P_opt(t) = |E(t)|^2 must be >= 0.
%   - Any tiny negative undershoot from resample(x, 4, 1) is clamped to 0.
%   - P_opt(t) is scaled so mean(P_opt(t)) == P_rx_W = 10^((P_rx_dBm - 30)/10).
%   - The optical field entering the fiber/photodetector is E(t) = sqrt(P_opt(t)).
%
% Inputs:
%   s_t      - Unipolar baseband waveform at SPS = 8 (non-negative intensity)
%   P_rx_dBm - Target average received optical power [dBm] (e.g., -20 to 0 dBm)
%
% Outputs:
%   E_t      - Optical field envelope [sqrt(W)] satisfying mean(|E_t|^2) = P_rx_W
%   P_opt    - Instantaneous optical power [W]

    P_rx_W  = 10^((P_rx_dBm - 30) / 10);       % Convert dBm -> Watts
    p_clean = max(real(s_t), 0);               % Enforce non-negative optical intensity
    P_opt   = p_clean * (P_rx_W / mean(p_clean));
    E_t     = sqrt(P_opt);                     % Optical field envelope
end
