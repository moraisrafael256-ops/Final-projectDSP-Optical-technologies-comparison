function sens_dBm = calc_rx_sensitivity(P_rx_dBm, ber_vec, target_ber)
% CALC_RX_SENSITIVITY Estimate received optical power [dBm] for target_ber.
%
% Uses linear interpolation in log10(BER) vs. P_rx_dBm across the two points
% bracketing target_ber (e.g., 1e-3). Returns NaN if target_ber is not bracketed.

    if nargin < 3 || isempty(target_ber)
        target_ber = 1e-3;
    end

    % Keep only positive BER points so log10 is finite
    valid = (ber_vec > 0) & ~isnan(ber_vec);
    P_v   = P_rx_dBm(valid);
    B_v   = ber_vec(valid);

    sens_dBm = NaN;
    if length(P_v) < 2
        return;
    end

    % Find the first downward crossing across target_ber
    idx = find(B_v(1:end-1) >= target_ber & B_v(2:end) <= target_ber, 1, 'first');
    if isempty(idx)
        return;
    end

    % Linearly interpolate P_rx_dBm in log10(BER) space
    y1 = log10(B_v(idx));
    y2 = log10(B_v(idx + 1));
    yt = log10(target_ber);
    if y1 == y2
        sens_dBm = P_v(idx);
    else
        sens_dBm = P_v(idx) + (yt - y1) * (P_v(idx + 1) - P_v(idx)) / (y2 - y1);
    end
end
