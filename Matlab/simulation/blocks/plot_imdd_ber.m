function plot_imdd_ber(P_rx_dBm, ber_matrix, SR_list, mod_type, title_suffix, ber_ref_matrix, ref_label)
% PLOT_IMDD_BER Plot BER vs. received optical power P_RX [dBm] across baud rates.
%
% Inputs:
%   P_rx_dBm       - Vector of received optical power levels [dBm] (e.g., -20:0.5:0)
%   ber_matrix     - Matrix of size [length(SR_list) x length(P_rx_dBm)]
%   SR_list        - Vector of symbol rates [Hz] (e.g., [50e9, 100e9, 200e9])
%   mod_type       - 'PAM2' or 'PAM4'
%   title_suffix   - Optional title label
%   ber_ref_matrix - (optional) Baseline BER matrix (e.g., Task 4.1) plotted dashed
%   ref_label      - (optional) Legend tag for baseline (default: 'Task 4.1 NRZ')

    if nargin < 5 || isempty(title_suffix)
        title_suffix = 'IM-DD System';
    end
    has_ref = (nargin >= 6) && ~isempty(ber_ref_matrix);
    if nargin < 7 || isempty(ref_label)
        ref_label = 'Task 4.1 NRZ';
    end

    colors  = {'b', 'r', 'm', 'g'};
    markers = {'o', 'x', 's', '^'};

    figure;
    hold on;
    leg = {};
    for r = 1:length(SR_list)
        c  = colors{mod(r - 1, length(colors)) + 1};
        mk = markers{mod(r - 1, length(markers)) + 1};
        sr_ghz = SR_list(r) / 1e9;

        semilogy(P_rx_dBm, ber_matrix(r, :), [c '-' mk], 'LineWidth', 1.5, 'MarkerSize', 5);
        if has_ref
            leg{end+1} = sprintf('%.0f Gbaud (Task 4.2 Bessel)', sr_ghz);
            semilogy(P_rx_dBm, ber_ref_matrix(r, :), [c '--'], 'LineWidth', 1.2);
            leg{end+1} = sprintf('%.0f Gbaud (%s)', sr_ghz, ref_label);
        else
            leg{end+1} = sprintf('S_R = %.0f Gbaud', sr_ghz);
        end
    end

    % Reference line at BER = 1e-3 for reading receiver sensitivity
    yline(1e-3, 'k:', 'LineWidth', 1.1);
    leg{end+1} = 'Sensitivity Target (BER = 10^{-3})';

    set(gca, 'YScale', 'log');
    grid on;
    ylim([1e-6, 1]);
    xlim([min(P_rx_dBm), max(P_rx_dBm)]);
    xlabel('Received Optical Power P_{RX} [dBm]');
    ylabel('Bit Error Rate (BER)');
    title(sprintf('%s — %s', mod_type, title_suffix));
    legend(leg, 'Location', 'southwest');
end
