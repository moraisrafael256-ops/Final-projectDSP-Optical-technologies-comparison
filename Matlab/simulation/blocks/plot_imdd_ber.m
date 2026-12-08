function plot_imdd_ber(P_rx_dBm, ber_matrix, SR_list, mod_type, title_suffix)
% PLOT_IMDD_BER Plot BER vs. received optical power P_RX [dBm] across baud rates.
%
% Inputs:
%   P_rx_dBm     - Vector of received optical power levels [dBm] (e.g., -20:1:0)
%   ber_matrix   - Matrix of size [length(SR_list) x length(P_rx_dBm)]
%   SR_list      - Vector of symbol rates [Hz] (e.g., [50e9, 100e9, 200e9])
%   mod_type     - 'PAM2' or 'PAM4'
%   title_suffix - Optional title label (e.g., 'Task 4.1 IM-DD (Ideal BW)')

    if nargin < 5 || isempty(title_suffix)
        title_suffix = 'Task 4.1 IM-DD';
    end

    styles = {'b-o', 'r-x', 'm-s', 'g-^'};

    figure;
    hold on;
    leg = cell(1, length(SR_list));
    for r = 1:length(SR_list)
        st = styles{mod(r - 1, length(styles)) + 1};
        semilogy(P_rx_dBm, ber_matrix(r, :), st, 'LineWidth', 1.5, 'MarkerSize', 6);
        leg{r} = sprintf('S_R = %.0f Gbaud', SR_list(r) / 1e9);
    end

    set(gca, 'YScale', 'log');
    grid on;
    ylim([1e-5, 1]);
    xlim([min(P_rx_dBm), max(P_rx_dBm)]);
    xlabel('Received Optical Power P_{RX} [dBm]');
    ylabel('Bit Error Rate (BER)');
    title(sprintf('%s — %s', mod_type, title_suffix));
    legend(leg, 'Location', 'southwest');
end
