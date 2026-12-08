# Off-grid small wind turbine for a house in Metline, Tunisia

Design, sizing and simulation of a 3 kW stand-alone wind power system for a house of three to four people near Metline (Bizerte, Tunisia). The house has no grid connection, so the system has to cover about 10 kWh a day with a battery for calm periods.

The work covers the whole chain: wind resource, rotor, permanent-magnet generator, power electronics, MPPT control, battery, inverter, dump load and load management. MATLAB checks the energy balance over a full year, hour by hour. PSIM checks the converters and the control at the microsecond scale.

![System architecture](assets/architecture.png)

## Main results

| Quantity | Calculated | Simulated | Gap |
|---|---|---|---|
| Mean turbine power at 6 m/s | 783 W | 783 W | 0 % |
| Annual energy at the generator | 5,487 kWh/yr | 5,460 kWh/yr | −0.5 % |
| Generator voltage and frequency at 350 rpm | 87.1 V, 46.7 Hz | 87 V, 46.7 Hz | ≈ 0 % |
| Generator torque | 89 N·m | 90 N·m | +1 % |
| Rotor speed under MPPT at 11 / 9 / 7 m/s | 36.67 / 30.0 / 23.3 rad/s | 36.43 / 29.9 / 23.3 rad/s | ≤ 0.7 % |
| Inverter output voltage and THD | 230 V, < 5 % | 229.3 V, 0.13 % | −0.3 % |
| Dump-load regulation, bus recovery | < 50 ms | 20 ms | met |
| Energy sent to the dump load | 10 % assumed | 37 % | assumption wrong |

All five PSIM circuits match the hand calculations within 10 %, most within 3 %. The year-long simulation found the one weak assumption: wind comes in long spells, so the battery fills up during windy weeks and 37 % of the energy is dumped, against the 10 % assumed in the sizing. Essential loads (fridge, lighting, water pump) still lose power for only 15 hours a year, because the load-shedding scheme cuts the air conditioning and deferrable appliances first.

| Worst week of the simulated year | MPPT at 11 m/s (PSIM) |
|---|---|
| ![Worst week](assets/worst_week.png) | ![MPPT](assets/mppt_11ms.png) |

## System at a glance

- Turbine: horizontal axis, three blades, 3.6 m diameter, 3 kW at 11 m/s, passive furling above that.
- Generator: direct-drive outer-rotor PMSG, 16 poles, 24 slots, 92.4 % efficient at the rated point.
- Power electronics: three-phase diode bridge, then a two-phase interleaved four-switch buck-boost at 20 kHz.
- Control: MPPT by optimal torque, T* = k_opt·Ω², with no anemometer.
- Storage: 51.2 V LiFePO4 battery, 16S2P, 28.7 kWh, about two days of autonomy.
- Inverter: isolated chopper up to 400 V, then an IGBT H-bridge with an LC filter, 3 kW continuous and 6 kVA for 5 s.
- Protection: PWM-controlled dump resistor holding the bus at 56 V, priority-based load shedding, three independent brakes.

## Repository layout

```
├── docs/
│   ├── 1-design.pdf          architecture and component choices
│   ├── 2-sizing.pdf          ratings of every component
│   ├── 3-simulation.pdf      MATLAB and PSIM results compared with the calculations
│   └── latex/                LaTeX sources, images and the script that draws the plots
├── matlab/                   annual hour-by-hour energy simulation
├── psim/                     the five PSIM circuits
├── slides/                   results presentation (PDF and PowerPoint)
└── assets/                   images used in this README
```

## Running the MATLAB simulation

Works in MATLAB R2016b or later and in GNU Octave.

```matlab
cd matlab
annual_simulation
```

It prints the results of the three parts (theoretical production, hourly year, sensitivity to 5 and 7 m/s) and saves the figures in `matlab/results/`. The random seed is fixed, so the numbers above come out the same on every run. See [matlab/README.md](matlab/README.md) for the model.

## PSIM circuits

The circuits were built in PSIM 11.0.3 (demo version) and open only in PSIM. [psim/README.md](psim/README.md) lists what each one tests, its parameters and its results, with screenshots, for anyone without the software.

## Building the reports

```bash
cd docs/latex
python figures/figures.py      # optional: redraws the plots (needs numpy and matplotlib)
pdflatex 1-design.tex          # run twice for the table of contents
pdflatex 2-sizing.tex
pdflatex 3-simulation.tex
```

## Limitations

- PSIM components are ideal, so simulated efficiencies are optimistic.
- The DC-DC converter is simulated on one phase and in buck mode only.
- The turbine model is a linearised torque at constant wind, with reduced inertia.
- The MPPT current loop leaves a residual oscillation near 100 Hz on the rectified voltage.
- The circuits are simulated separately, never as one complete chain.
- The annual simulation uses synthetic wind, not measurements from the site.

The simulation report ends with the next steps for each of these.

## Context and team

Course project in electrical machines, 4th year Industrial Computing and Automation, INSAT (University of Carthage), 2026–2027.

Team: Nour El Houda Latrech, Mariem Khlaifi, Cyrine Riahi, Salma Trabelsi and Amrou Mustapha Ben Lamine.

## License

[MIT](LICENSE)
