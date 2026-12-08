# Task 4.1 — Modular Communications System (PAM2 / PAM4 IM-DD)

Complete modular MATLAB simulation environment covering **Tasks 1, 2.1, 3.1–3.4, and Task 4.1 (PAM2/PAM4 IM-DD with Photodetector, Thermal Noise, and RX Amplitude Normalization, Slide 16)**.

## Quick Start
1. Open MATLAB and set your Current Folder to `task4_1_modular_comm_system/`.
2. **Task 4.1 (IM-DD PAM2 & PAM4):** Run `run_task4_1_imdd.m`.
   - Simulates **PAM2** and **PAM4** with NRZ pulse shaping (`SPS = 2 -> 8`), optical intensity scaling (`P_RX = -20` to `0 dBm`), square-law photodetector (`i(t) = R*|r(t)|^2`, `R = 0.8 A/W`), thermal noise (`PSD_T = 15 pA/sqrt(Hz)`, `RX_BW = SR`), ADC (`8 -> 2`), matched NRZ filter, `2 -> 1` downsampling, and **Average Power Scaling** before fixed-threshold decision.
   - Sweeps **50, 100, and 200 Gbaud** and plots BER vs. received optical power `P_RX [dBm]`.
3. **Previous Tasks:** `run_ber_wrapper.m` (Task 3.2), `run_task3_3_dcf_limitations.m` (Task 3.3), and `run_task3_4_rx_cdc.m` (Task 3.4) remain intact.

## New & Updated Files for Task 4.1
- `blocks/imdd_optical_modulator.m` — Shifts bipolar PAM2/PAM4 to non-negative optical intensity, scales average optical power to `P_RX [dBm]`, and returns optical field `E(t) = sqrt(P_opt(t))`.
- `blocks/photodetector.m` — Square-law direct detection `i(t) = R * |r(t)|^2` (`R = 0.8 A/W`).
- `blocks/add_thermal_noise.m` — Adds white Gaussian thermal noise `i_th(t)` with `sigma_T = PSD_T * sqrt(RX_BW)` (scaled by `sqrt(osr)` at 8 SPS to match the ADC anti-aliasing bandwidth).
- `blocks/normalize_rx_amplitude.m` — DC removal + Average Power Scaling before the decision block so nominal symbol levels stay fixed at `{-1, +1}` (PAM2) or `{-3, -1, +1, +3}` (PAM4) regardless of `P_RX`.
- `blocks/plot_imdd_ber.m` — Plots BER vs. received optical power `P_RX [dBm]` across 50, 100, and 200 Gbaud.
- `imdd_system.m` — Modular end-to-end IM-DD communications chain (structured with clean hooks for Task 4.2 4th-order Bessel filter and Task 4.3 optical fiber).
- `get_system_config.m` — Adds IM-DD parameters (`R = 0.8`, `PSD_T = 15e-12`, `rx_bw_factor = 1.0`).
- `run_task4_1_imdd.m` — Top-level wrapper sweeping `P_RX = -20:1:0 dBm` across `50, 100, 200 Gbaud` for PAM2 and PAM4.
