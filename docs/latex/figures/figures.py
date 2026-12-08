"""Generate the plots used in the design and sizing reports.

Run from docs/latex:  python figures/figures.py
Requires numpy and matplotlib. PDFs are written to docs/latex/images/.
"""
from pathlib import Path

import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
import numpy as np

OUT = Path(__file__).resolve().parent.parent / "images"
OUT.mkdir(exist_ok=True)

# ---------------- project data (from the sizing report)
RHO, R = 1.2, 1.8
CP_MAX, LAMBDA_OPT = 0.40, 6.0
K_P = 2.25                      # P = K_P v^3 at the generator terminals (W)
V_IN, V_RATED, V_OUT, P_RATED = 3, 11, 25, 3000
K_OPT = 0.066                   # MPPT gain, N m / (rad/s)^2

BLUE, ORANGE, GREY = "#1f4e79", "#d9731a", "#7f7f7f"
plt.rcParams.update({
    "font.family": "serif", "font.size": 9, "axes.grid": True, "grid.alpha": 0.3,
    "axes.spines.top": False, "axes.spines.right": False, "figure.dpi": 150,
})


def rayleigh(v, vm):
    return np.pi * v / (2 * vm**2) * np.exp(-np.pi * v**2 / (4 * vm**2))


def power_curve(v):
    v = np.asarray(v, dtype=float)
    p = np.where((v >= V_IN) & (v <= V_RATED), K_P * v**3, 0.0)
    return np.where((v > V_RATED) & (v <= V_OUT), P_RATED, p)


def cp(lam):
    return np.clip(CP_MAX * (lam / LAMBDA_OPT) * (2 - lam / LAMBDA_OPT), 0, None)


def save(fig, name):
    fig.tight_layout()
    fig.savefig(OUT / name)
    plt.close(fig)


# 1. Rayleigh distributions
v = np.linspace(0, 25, 500)
fig, ax = plt.subplots(figsize=(5.2, 2.8))
for vm, c, lab in [(5, GREY, "5 m/s"), (6, BLUE, "6 m/s (design value)"), (7, ORANGE, "7 m/s")]:
    ax.plot(v, rayleigh(v, vm), color=c, lw=1.5, label=r"$\bar v$ = " + lab)
ax.set_xlabel("Wind speed $v$ (m/s)"); ax.set_ylabel("Probability density $f(v)$")
ax.set_xlim(0, 25); ax.set_ylim(0); ax.legend(frameon=False)
save(fig, "fig_rayleigh.pdf")

# 2. Hourly load profile
h = np.arange(24)
loads = {
    "Fridge": np.full(24, 50.0),
    "Small appliances, misc.": np.full(24, 1000 / 24),
    "Water pump": 750.0 * (h == 7),
    "Washing machine": 300.0 * (h == 10),
    "Computer": 50.0 * ((h >= 8) & (h < 18)),
    "Air conditioning": 900.0 * ((h >= 13) & (h < 17)),
    "TV and lighting": 180.0 * ((h >= 18) & (h < 23)),
}
colors = ["#7f7f7f", "#bfbfbf", "#3a7d2c", "#8e7cc3", "#1f4e79", "#d9731a", "#c9a227"]
fig, ax = plt.subplots(figsize=(5.6, 3.0))
bottom = np.zeros(24)
for (name, p), c in zip(loads.items(), colors):
    ax.bar(h + 0.5, p / 1000, bottom=bottom / 1000, width=0.9, color=c, label=name)
    bottom += p
ax.set_xlim(0, 24); ax.set_xticks(range(0, 25, 2))
ax.set_xlabel("Hour of the day"); ax.set_ylabel("Mean power (kW)")
ax.set_title(f"Energy: {bottom.sum()/1000:.2f} kWh/day; hourly peak: {bottom.max()/1000:.2f} kW", fontsize=9)
ax.legend(ncol=2, fontsize=7, frameon=False, loc="upper left")
ax.set_ylim(0, 1.45)
save(fig, "fig_load_profile.pdf")

# 3. Cp(lambda)
lam = np.linspace(0, 12, 300)
fig, ax = plt.subplots(figsize=(5.2, 2.6))
ax.plot(lam, cp(lam), color=BLUE, lw=1.5)
ax.axhline(16 / 27, color=GREY, ls="--", lw=0.8)
ax.text(0.2, 16 / 27 + 0.01, "Betz limit (0.593)", color=GREY, fontsize=8)
ax.plot([LAMBDA_OPT], [CP_MAX], "o", color=ORANGE)
ax.annotate(r"$\lambda_{opt}$ = 6 ; $C_p$ = 0.40", (6, 0.4), (7.2, 0.47),
            arrowprops=dict(arrowstyle="->", color=ORANGE), fontsize=8)
ax.set_xlabel(r"Tip-speed ratio $\lambda$"); ax.set_ylabel("Power coefficient $C_p$")
ax.set_xlim(0, 12); ax.set_ylim(0, 0.65)
save(fig, "fig_cp_lambda.pdf")

# 4. Power curve
vv = np.linspace(0, 30, 3001)
fig, ax = plt.subplots(figsize=(5.2, 2.7))
ax.plot(vv, power_curve(vv) / 1000, color=BLUE, lw=1.5)
for x, lab in [(V_IN, "cut-in"), (V_RATED, "rated"), (V_OUT, "cut-out")]:
    ax.axvline(x, color=GREY, ls="--", lw=0.8)
    ax.text(x + 0.3, 3.3, lab, fontsize=7, color=GREY)
ax.set_xlabel("Wind speed $v$ (m/s)"); ax.set_ylabel("Power $P$ (kW)")
ax.set_xlim(0, 30); ax.set_ylim(0, 3.5)
save(fig, "fig_power_curve.pdf")

# 5. Mechanical power vs rotor speed, with the MPPT locus
om = np.linspace(0.01, 50, 400)
fig, ax = plt.subplots(figsize=(5.2, 2.9))
for w, c in zip([5, 7, 9, 11], ["#9dc3e6", "#5b9bd5", "#2e75b6", BLUE]):
    p = 0.5 * RHO * np.pi * R**2 * w**3 * cp(om * R / w)
    ax.plot(om, p / 1000, color=c, lw=1.3, label=f"{w} m/s")
ax.plot(om, K_OPT * om**3 / 1000, color=ORANGE, ls="--", lw=1.5,
        label=r"MPPT locus: $T^*\Omega = k_{opt}\Omega^3$")
ax.set_xlabel(r"Rotor speed $\Omega$ (rad/s)"); ax.set_ylabel("Mechanical power (kW)")
ax.set_xlim(0, 50); ax.set_ylim(0, 3.7); ax.legend(frameon=False, fontsize=8)
save(fig, "fig_mppt.pdf")

# 6. Contribution of each wind speed to the mean power
v = np.linspace(0, 26, 2000)
contrib = power_curve(v) * rayleigh(v, 6)
pm = np.trapezoid(contrib, v) if hasattr(np, "trapezoid") else np.trapz(contrib, v)
fig, ax = plt.subplots(figsize=(5.4, 2.8))
ax.fill_between(v, contrib, color=BLUE, alpha=0.25)
ax.plot(v, contrib, color=BLUE, lw=1.5)
ax.set_xlabel("Wind speed $v$ (m/s)"); ax.set_ylabel(r"$P(v)\,f(v)$ (W per m/s)", color=BLUE)
ax2 = ax.twinx(); ax2.spines["right"].set_visible(True)
ax2.plot(v, rayleigh(v, 6), color=ORANGE, ls="--", lw=1.2); ax2.set_ylabel("$f(v)$", color=ORANGE)
ax2.grid(False); ax.set_ylim(0); ax2.set_ylim(0)
ax.set_xlim(0, 26)
ax.set_title(rf"Mean power: $\bar P$ = {pm:.0f} W", fontsize=9)
save(fig, "fig_contribution.pdf")

# 7. Generator efficiency vs wind speed
wv = [3, 5, 7, 9, 11]
eta = [0.80, 0.90, 0.925, 0.929, 0.924]
fig, ax = plt.subplots(figsize=(4.6, 2.5))
ax.plot(wv, eta, "o-", color=BLUE)
ax.axhline(0.92, color=GREY, ls="--", lw=0.8)
ax.text(3.1, 0.922, "design value: 0.92", fontsize=7, color=GREY)
ax.set_xlabel("Wind speed (m/s)"); ax.set_ylabel("Generator efficiency")
ax.set_ylim(0.75, 0.95)
save(fig, "fig_gen_efficiency.pdf")

# 8. Rectified voltage and current vs wind speed
vdc = [30, 50, 69, 85, 100]
idc = [1.7, 5.3, 11.0, 19.0, 29.6]
fig, ax = plt.subplots(figsize=(4.8, 2.6))
ax.plot(wv, vdc, "o-", color=BLUE)
ax.axhline(51.2, color=GREY, ls="--", lw=0.8)
ax.text(3.1, 53, "bus voltage: 51.2 V", fontsize=7, color=GREY)
ax.set_xlabel("Wind speed (m/s)"); ax.set_ylabel(r"$V_{dc}$ under load (V)", color=BLUE)
ax2 = ax.twinx(); ax2.spines["right"].set_visible(True); ax2.grid(False)
ax2.plot(wv, idc, "s--", color=ORANGE); ax2.set_ylabel(r"$I_{dc}$ (A)", color=ORANGE)
save(fig, "fig_rectifier.pdf")

print("Figures written to", OUT)
