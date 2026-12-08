function r_norm = normalize_rx_amplitude(r_k, mod_type)
% NORMALIZE_RX_AMPLITUDE DC removal + Average Power Scaling before decision.
%
% Required for Tasks 4.1 & 4.2:
%   Because the optical received power P_RX varies from -20 dBm to 0 dBm, the
%   detected photocurrent amplitude varies by 100x. This block removes the DC
%   bias and scales the AC signal to fixed nominal symbol power so the standard
%   decision block can use fixed thresholds:
%     - PAM2: nominal levels {-1, +1}           -> E[S^2] = 1
%     - PAM4: nominal levels {-3, -1, +1, +3}   -> E[S^2] = 5
%
% Inputs:
%   r_k      - Received electrical symbols after RX filter & downsampling
%   mod_type - 'PAM2' or 'PAM4'
%
% Output:
%   r_norm   - Zero-mean, average-power-normalized symbols ready for decide_symbols()

    switch upper(mod_type)
        case 'PAM2'
            P_target = 1.0;   % mean([-1, +1].^2) = 1
        case 'PAM4'
            P_target = 5.0;   % mean([-3, -1, +1, +3].^2) = 5
        otherwise
            error('normalize_rx_amplitude supports PAM2 and PAM4 (got %s).', mod_type);
    end

    % 1. Remove DC component (proportional to R * P_RX)
    r_ac = r_k - mean(r_k);

    % 2. Simple Average Power Scaling to match nominal constellation variance
    P_meas = mean(abs(r_ac).^2);
    if P_meas > 0
        r_norm = r_ac * sqrt(P_target / P_meas);
    else
        r_norm = r_ac;
    end
end
