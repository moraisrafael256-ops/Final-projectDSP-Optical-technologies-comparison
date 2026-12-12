function plot_imdd_psd(r_opt, i_t, F_samp, cfg, title_str)
% PLOT_IMDD_PSD Compare optical PSD before detection vs. electrical PSD after
% square-law photodetection (before thermal noise) to visualize spectral fading.
%
% Physics (Task 4.3, Slide 18):
%   - Optical fiber H_CD(f) = exp(j*(beta2/2)*(2*pi*f)^2*L1) is all-pass, so
%     the optical PSD before detection |R(f)|^2 has NO amplitude notches.
%   - Square-law direct detection i(t) = R*|r(t)|^2 beats upper/lower sidebands
%     with the carrier, creating chromatic-dispersion power fading:
%         H_IMDD(f) ~ cos((pi * lambda^2 * D1 * L1 / c) * f^2)
%     with deep spectral nulls at:
%         f_n = sqrt((2*n - 1) * c / (2 * lambda^2 * |D1| * L1)),  n = 1, 2, ...
%
% Inputs:
%   r_opt     - Optical field envelope after fiber, before photodetector
%   i_t       - Photodetector output current, before adding thermal noise
%   F_samp    - Sampling frequency [Hz] (= 8 * SR)
%   cfg       - System config struct (for D1, L1, lambda, SR, mod_type)
%   title_str - Optional custom plot title

    if nargin < 5 || isempty(title_str)
        title_str = sprintf('%s PSD Before vs. After Detection (L_1=%.0f km, D_1=%.0f ps/nm-km, S_R=%.0f Gbaud)', ...
            cfg.mod_type, cfg.L1 / 1e3, cfg.D1 * 1e6, cfg.SR / 1e9);
    end

    % Remove DC carrier/mean so the modulation spectrum and fading notches are
    % cleanly visible on a normalized dB scale (without a huge DC impulse).
    r_ac = r_opt - mean(r_opt);
    i_ac = i_t   - mean(i_t);

    % Welch averaged periodogram (smooth PSD estimate)
    nfft = min(4096, 2^nextpow2(floor(length(r_ac) / 8)));
    win  = hann(nfft);
    nover = floor(nfft / 2);

    [P_opt, f_opt] = pwelch(r_ac, win, nover, nfft, F_samp, 'centered');
    [P_el,  f_el]  = pwelch(i_ac, win, nover, nfft, F_samp, 'centered');

    % Normalize both PSDs to 0 dB peak for direct visual overlay
    P_opt_dB = 10 * log10(P_opt / max(P_opt) + eps);
    P_el_dB  = 10 * log10(P_el  / max(P_el)  + eps);

    f_GHz = f_opt / 1e9;

    figure;
    plot(f_GHz, P_opt_dB, 'b-', 'LineWidth', 1.4); hold on;
    plot(f_el / 1e9, P_el_dB, 'r-', 'LineWidth', 1.4);

    % Overlay theoretical spectral fading null frequencies f_1, f_2, f_3
    c = 3e8;
    f_lim_GHz = min(1.5 * cfg.SR / 1e9, F_samp / (2e9));
    if cfg.enable_fiber && cfg.L1 > 0 && abs(cfg.D1) > 0
        for n = 1:3
            f_null_GHz = sqrt((2*n - 1) * c / (2 * cfg.lambda^2 * abs(cfg.D1) * cfg.L1)) / 1e9;
            if f_null_GHz <= f_lim_GHz
                xline( f_null_GHz, 'k--', 'LineWidth', 1.0, 'HandleVisibility', 'off');
                xline(-f_null_GHz, 'k--', 'LineWidth', 1.0, 'HandleVisibility', 'off');
            end
        end
    end

    grid on;
    xlim([-f_lim_GHz, f_lim_GHz]);
    ylim([-45, 5]);
    xlabel('Frequency f [GHz]');
    ylabel('Normalized PSD [dB]');
    title(title_str);
    legend('Before Detection (Optical r(t))', 'After Detection (Electrical i(t), Spectral Fading)', ...
        'Location', 'south');
end
