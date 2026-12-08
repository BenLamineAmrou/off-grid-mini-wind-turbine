# PSIM circuits

Five circuits built in PSIM 11.0.3 (demo version). The chain is built one element at a time, so each fault can be traced to one block. Circuits 4 and 5 test the downstream stage and the DC bus protection on their own.

The demo version saves at most 6,000 points and has no subcircuits. The time step stays at 1 µs; only *Print Step* and *Print Time* change, which does not affect accuracy.

Screenshots are in [`docs/latex/images/`](../docs/latex/images/). The full discussion is in [`docs/3-simulation.pdf`](../docs/3-simulation.pdf).

## Circuit 1: PMSG at fixed speed with a diode bridge

`circuit1_pmsg_diode_bridge.psimsch`

Tests the generator alone at 350 rpm, with no turbine dynamics.

- PMSM: Rs = 0.102 Ω, Ld = Lq = 1.2 mH, 352 V/krpm, 16 poles; constant-speed load at 350 rpm
- Diode bridge, Ce = 2.2 mF (initial voltage 123 V), load resistor 3.38 Ω (10 kΩ at no load)
- Step 10 µs, 0.25 s

| Quantity | Calculated | Simulated |
|---|---|---|
| No-load line voltage | 87.1 V (123 V peak) | 123 V peak |
| Frequency | 46.7 Hz | 46.7 Hz |
| DC voltage / current under load | 100 V / 29.6 A | 102.2 V / 30.2 A |
| Torque | 89 N·m | 90 N·m |

![Circuit 1 under load](../docs/latex/images/m1_load.png)

## Circuit 2: DC-DC converter and battery

`circuit2_dcdc_battery.psimsch`

Replaces the load resistor with the converter and a 51.2 V battery. At 350 rpm the rectified voltage is above the battery voltage, so the buck-boost runs in buck mode and is modelled as a MOSFET and a free-wheeling diode, on one phase, in open loop with D = 0.512.

| Quantity | Calculated | Simulated |
|---|---|---|
| Input voltage | 100 V | 101.2 V |
| Inductor current ripple | 8.3 A | 8.7 A |
| Current to the battery | 56 A | 61.6 A (ideal switches, no losses) |

## Circuit 3: turbine and MPPT control

`circuit3_turbine_mppt.psimsch`

The turbine drives the generator. It is modelled as a General-type Load, T = Tc + k1·Ω, which is exact for a parabolic Cp(λ). The MPPT computes P* = 0.92 × 0.066·Ω³, divides it by the filtered DC voltage, and a PI loop on the bridge current sets the chopper duty cycle.

| Wind | Ω calculated | Ω simulated | λ simulated |
|---|---|---|---|
| 11 m/s | 36.67 rad/s | 36.43 rad/s | 5.96 |
| 9 m/s | 30.0 rad/s | 29.9 rad/s | 5.98 |
| 7 m/s | 23.3 rad/s | 23.3 rad/s | 6.0 |

At 11 m/s the turbine captures 3,253 W, which is 99.8 % of the maximum. Getting there took three fixes: the current sensor was wired to the power line instead of its output, the generator inductance and Ce resonate near 70 Hz, and the PI had to be retuned to Kp = 0.002, τ = 10 ms.

![Circuit 3 at 11 m/s](../docs/latex/images/m3_11ms.png)

## Circuit 4: inverter and LC filter

`circuit4_inverter_lc_filter.psimsch`

400 V DC source (standing for inverter stage 1), IGBT H-bridge with unipolar PWM at 20 kHz (m = 0.81), Lf = 1 mH, Cf = 10 µF.

| Quantity | Calculated | Simulated |
|---|---|---|
| Output voltage, 17.6 Ω (3 kW) | 230 V | 229.3 V |
| Output voltage, 8.8 Ω (6 kVA) | 230 V ± 10 % | 229.2 V |
| THD | < 5 % | 0.13 % |

## Circuit 5: dump load

`circuit5_dump_load.psimsch`

Battery full, charge contactor open. A 56 A current source stands for the DC-DC output, so the bus voltage is free to rise. A PI loop (Kp = 0.1, τ = 5 ms) drives the chopper of the 0.75 Ω resistor to hold the bus at 56 V. A 1 kW load is removed at 0.25 s.

| Quantity | Calculated | Simulated |
|---|---|---|
| Duty cycle with / without the load | 0.508 / 0.75 | 0.508 / 0.75 |
| Bus voltage | 56 V | 56.0 V |
| Recovery after the load is removed | < 50 ms | ≈ 20 ms (57.5 V peak) |
