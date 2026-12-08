function [r_elec, i_th, sigma_T] = add_thermal_noise(i_t, PSD_T, RX_BW, osr)
% ADD_THERMAL_NOISE Add receiver thermal noise current i_th(t) (Task 4.1, Slide 16).
%
% Physics & Sampling-Rate Scaling:
%   - One-sided thermal noise current spectral density: PSD_T = 15 pA/sqrt(Hz).
%   - In-band thermal noise std dev: sigma_T = PSD_T * sqrt(RX_BW) [A].
%   - In Task 4.1, noise is added at 8 SPS before adc_resample(x, 2, 8), whose
%     1/4-band anti-aliasing filter reduces white noise variance by osr (= 4).
%     Scaling by sqrt(osr) ensures the exact in-band noise std dev after the
%     ADC and unit-energy NRZ matched filter equals sigma_T = PSD_T * sqrt(RX_BW).
%
% Inputs:
%   i_t   - Photodetector output current [A]
%   PSD_T - Thermal noise spectral density [A/sqrt(Hz)] (15e-12)
%   RX_BW - Receiver noise bandwidth [Hz] (Task 4.1: SR; Task 4.2: 0.75*SR)
%   osr   - Oversampling noise-bandwidth factor (4 for Task 4.1 ADC 8->2; 1 if no decimation filter)
%
% Outputs:
%   r_elec  - Noisy electrical current i(t) + i_th(t) [A]
%   i_th    - Generated thermal noise current vector [A]
%   sigma_T - Target in-band thermal noise standard deviation [A]

    if nargin < 4 || isempty(osr)
        osr = 1;
    end

    sigma_T    = PSD_T * sqrt(RX_BW);
    sigma_samp = sqrt(osr) * sigma_T;
    i_th       = sigma_samp * randn(size(i_t));
    r_elec     = i_t + i_th;
end
