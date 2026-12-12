# Task 4.3 — Modular Communications System (IM-DD with 2 km Optical Fiber & Spectral Fading)

Complete modular MATLAB simulation environment covering **Tasks 1, 2.1, 3.1–3.4, 4.1, 4.2, and 4.3 (PAM2/PAM4 IM-DD with 2 km Fiber, 4th-Order Bessel RX Filter, and Pre/Post-Detection PSD Spectral Fading, Slide 18)**.

## Quick Start
1. Open MATLAB and set your Current Folder to `task4_3_modular_comm_system/`.
2. **Task 4.3 (IM-DD with Fiber + Spectral Fading PSD):** Run `run_task4_3_imdd_fiber.m`.
   - Simulates **PAM2** and **PAM4** over **$L_1 = 2\text{ km}$** fiber for **$D_1 = 17\text{ ps/(nm}\cdot\text{km)}$** and **$D_1 = 1\text{ ps/(nm}\cdot\text{km)}$** across **50, 100, and 200 Gbaud** (`P_RX = -20` to `0 dBm`).
   - Uses the Task 4.2 **4th-order Bessel receiver filter** ($f_{3\text{dB}} = 0.75 S_R$), `8 -> 1` downsampling, and Average Power Scaling before fixed-threshold decision.
   - Plots **before-detection optical PSD** (`r(t)`) vs. **after-detection electrical PSD** (`i(t)` before thermal noise) using Welch's method (`pwelch`), clearly revealing chromatic-dispersion **spectral fading notches** at $f_n = \sqrt{(2n-1)c / (2\lambda^2 D_1 L_1)}$.
3. **Previous Tasks:** All earlier wrappers (`run_task4_2_bessel_imdd.m`, `run_task4_1_imdd.m`, `run_task3_4_rx_cdc.m`, `run_task3_3_dcf_limitations.m`, `run_ber_wrapper.m`) continue to work unchanged.

## New & Updated Files for Task 4.3
- `blocks/plot_imdd_psd.m` — Computes and overlays Welch PSD (`pwelch`) before photodetection (`r(t)`) and after photodetection before thermal noise (`i(t)`), marking the theoretical spectral fading nulls.
- `run_task4_3_imdd_fiber.m` — Top-level Task 4.3 wrapper running both `D1 = 17` and `D1 = 1 ps/(nm*km)` for PAM2 & PAM4 across 50/100/200 Gbaud, plus pre/post-detection PSD spectral fading plots.
- `imdd_system.m` — Activates the optical fiber block (`fiber(r_opt, f, cfg.D1, cfg.lambda, cfg.L1)`) before `photodetector()` when `cfg.enable_fiber` is `true`, and returns optional diagnostic signals (`diag.r_opt`, `diag.i_t`, `diag.F_samp`) for PSD analysis.
