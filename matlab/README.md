# Annual energy simulation

Hour-by-hour energy balance of the off-grid system over one year (8,760 hours).

## Files

| File | Role |
|---|---|
| `annual_simulation.m` | Main script. Holds every parameter, runs the three parts and saves the figures. |
| `synthetic_wind.m` | Generates the hourly wind series. |
| `simulate_year.m` | Runs the hourly balance: production, battery, dump load, load shedding. |
| `results/` | Figures produced by the script. |

## Model

**Part A, theoretical production.** The power curve at the generator terminals (P = 2.25·v³ from 3 to 11 m/s, 3 kW from 11 to 25 m/s) is multiplied by the Rayleigh density for a 6 m/s mean and integrated. That gives the mean power. An overall factor of 0.8 covers turbulence, yaw misalignment and downtime.

**Part B, one year hour by hour.** The wind is the magnitude of a 2-D vector whose components are AR(1) Gaussian processes with φ = 0.95. The magnitude follows a Rayleigh distribution and keeps realistic hour-to-hour persistence. A 15 % afternoon sea breeze is added, then the series is scaled to a mean of exactly 6 m/s.

Each hour, the production feeds the house first. The surplus charges the battery (56 A at most), and whatever is left once the battery is full goes to the dump load. When production falls short, the battery covers the difference. Loads are shed by priority as the state of charge drops:

| Priority | Loads | Shed at SOC |
|---|---|---|
| P4 | Air conditioning | 35 % |
| P3 | Washing machine, small appliances | 30 % |
| P2 | Computer, TV | 25 % |
| P1 | Fridge, lighting, water pump (inverter off) | 20 % |

Loads reconnect with a 5 % hysteresis.

**Part C, sensitivity.** Parts A and B are repeated for mean winds of 5 and 7 m/s.

## Output at 6 m/s

```
Energy at generator terminals     :   5460 kWh/yr (sizing: 5487 kWh/yr, -0.5 %)
Energy sent to the dump load      :   2014 kWh/yr (36.9 % of production)
LPSP (unserved energy)            :   4.71 %
Hours without power (P1 shed)     :     15 h (0.2 %)
Minimum SOC                       :   20.0 %
```

| Mean wind | Simulated energy | Dumped | LPSP | Hours without power |
|---|---|---|---|---|
| 5 m/s | 3,618 kWh/yr | 758 kWh/yr | 19.5 % | 228 h |
| 6 m/s | 5,460 kWh/yr | 2,014 kWh/yr | 4.7 % | 15 h |
| 7 m/s | 7,328 kWh/yr | 3,643 kWh/yr | 0.45 % | 0 h |

The LPSP depends a lot on the persistence φ. Longer calm spells drain the battery further, so a measured wind series from the site would make the result more reliable.
