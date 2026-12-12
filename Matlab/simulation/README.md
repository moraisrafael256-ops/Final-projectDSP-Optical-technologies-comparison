# Task 4.2 — Modular Communications System (IM-DD with 4th-Order Bessel RX Filter)

Complete modular MATLAB simulation environment covering **Tasks 1, 2.1, 3.1–3.4, 4.1, and 4.2 (IM-DD Bandwidth Limitation with 4th-Order Bessel Filter at 0.75*SR, Slide 17)**.

## Quick Start
1. Open MATLAB and set your Current Folder to `task4_2_modular_comm_system/`.
2. **Task 4.2 (Bessel RX Filter vs. Task 4.1 Baseline):** Run `run_task4_2_bessel_imdd.m`.
   - Simulates **PAM2** and **PAM4** across **50, 100, and 200 Gbaud** from `-20` to `0 dBm` (`0.5 dB` steps) using adaptive error counting (`min_errors = 100`) and 50-symbol edge-transient trimming.
   - Compares **Task 4.2** (4th-order Bessel filter at $f_{3\text{dB}} = 0.75 S_R$ + `8 -> 1` downsampling + Average Power Scaling) directly against **Task 4.1** (Ideal NRZ RX).
   - Prints a **Receiver Sensitivity & Penalty Table** at $\text{BER} = 10^{-3}$ [dBm and dB penalty] and overlays Task 4.2 vs. Task 4.1 BER curves.
3. **Previous Tasks:** `run_task4_1_imdd.m`, `run_task3_4_rx_cdc.m`, `run_task3_3_dcf_limitations.m`, and `run_ber_wrapper.m` remain intact.

## New & Updated Files for Task 4.2
- `blocks/bessel_rx_filter.m` — Exact 4th-order Bessel low-pass filter with $-3\text{ dB}$ cutoff at $f_{3\text{dB}} = 0.75 S_R$ and DC group delay calculation for optimal `8 -> 1` eye-center sampling.
- `blocks/calc_rx_sensitivity.m` — Interpolates $\log_{10}(\text{BER})$ vs. $P_{\text{RX}}$ [dBm] to compute receiver sensitivity at $\text{BER} = 10^{-3}$.
- `run_task4_2_bessel_imdd.m` — Top-level Task 4.2 sweep, sensitivity-penalty quantifier, and comparison plotter.
- `imdd_system.m` — Supports `cfg.rx_filter_type = 'nrz'` (Task 4.1) and `'bessel'` (Task 4.2), uses consistent 8-SPS physical thermal noise, and trims 50 edge symbols before normalization/BER.
- `get_system_config.m` — Adds `cfg.rx_filter_type = 'nrz'` default.
- `blocks/plot_imdd_ber.m` — Supports optional dashed Task 4.1 baseline overlay and lowers y-axis to `1e-6`.
