function i_t = photodetector(r_t, R)
% PHOTODETECTOR Direct detection square-law photodetector (Task 4.1, Slide 16).
%
% Computes photocurrent:
%   i(t) = R * |r(t)|^2   [A]
%
% Inputs:
%   r_t - Received optical field envelope [sqrt(W)]
%   R   - Photodetector responsivity [A/W] (default: 0.8 A/W)
%
% Output:
%   i_t - Detected electrical photocurrent [A]

    if nargin < 2 || isempty(R)
        R = 0.8;
    end
    i_t = R * (abs(r_t).^2);
end
