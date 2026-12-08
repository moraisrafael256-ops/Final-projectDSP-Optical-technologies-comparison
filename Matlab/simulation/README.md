# Task 3.4 — Modular Communications System (RX DSP Electrical CDC)

Complete modular MATLAB simulation environment covering **Tasks 1, 2.1, 3.1, 3.2, 3.3, and 3.4 (Electrical CDC in RX DSP, Slide 15)**.

## Quick Start
1. Open MATLAB and set your Current Folder to `task3_4_modular_comm_system/`.
2. **Task 3.4 (Electrical CDC in RX DSP):** Run `run_task3_4_rx_cdc.m`.
   - Simulates **QPSK** and **16-QAM** at $S_R = 100\text{ Gbaud}$ over $L_1 = 20\text{ km}$ SMF ($D_1 = 17\text{ ps/(nm}\cdot\text{km)}$) with **no optical DCF**.
   - Performs chromatic dispersion compensation digitally in the receiver at **SPS = 2** ($F_{\text{samp,rx}} = 2 S_R = 200\text{ GHz}$) right after ADC (`8 -> 2`) and before the matched SSRC filter.
   - Plots BER/SER vs. $E_b/N_0$ ($\gamma_b$) against theory and uncompensated fiber, plus before/after constellations.
3. **Previous Tasks:** `run_ber_wrapper.m` (Task 3.2) and `run_task3_3_dcf_limitations.m` (Task 3.3) continue to work unchanged.

## New & Updated Files for Task 3.4
- `blocks/rx_cdc.m` — Electrical CDC block in RX DSP at `SPS = 2` (`H_CDC(w) = exp(-j*(beta2/2)*w^2*L)`).
- `run_task3_4_rx_cdc.m` — Top-level wrapper for Slide 15 (QPSK & 16-QAM at 100 Gbaud, BER vs. $\gamma_b$).
- `get_system_config.m` — Adds `cfg.enable_rx_cdc` (default `false` so Tasks 3.1–3.3 stay backward-compatible).
- `comm_system.m` — Calls `rx_cdc()` right after `adc_resample()` and before the RX matched filter when `cfg.enable_rx_cdc` is `true`.
