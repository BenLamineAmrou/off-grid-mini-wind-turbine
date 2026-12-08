%% =====================================================================
%  Off-grid small wind turbine (Metline, Tunisia) -- annual energy simulation
%  ---------------------------------------------------------------------
%  Part A : theoretical annual production (Rayleigh distribution x power curve)
%  Part B : hour-by-hour simulation over one year
%           (wind, load, battery, dump load, priority-based load shedding)
%  Part C : sensitivity to the mean wind speed (5, 6 and 7 m/s)
%
%  Runs in MATLAB (R2016b or later) and GNU Octave.
%  Figures are saved as PNG files in the "results" folder.
%% =====================================================================
clear; close all; clc;

%% ---------------------------------------------------------------------
%  1. PARAMETERS (values from the sizing report, docs/2-sizing.pdf)
%% ---------------------------------------------------------------------
% Wind
v_mean     = 6;      % mean speed at 20 m (m/s)
phi_wind   = 0.95;   % hour-to-hour correlation (wind persistence)
breeze_amp = 0.15;   % afternoon sea-breeze amplitude (0 = no breeze)
seed       = 1;      % random seed

% Turbine (power curve at the generator terminals)
k_P        = 2.25;   % P = k_P * v^3 between v_cut_in and v_rated (W)
v_cut_in   = 3;      % cut-in speed (m/s)
v_rated    = 11;     % rated speed (m/s)
v_cut_out  = 25;     % cut-out speed (m/s)
P_rated    = 3000;   % rated power (W)
f_corr     = 0.8;    % overall correction factor (turbulence, yaw, availability)

% Efficiencies
eta_rect   = 0.97;   % diode rectifier
eta_dcdc   = 0.97;   % DC-DC converter
eta_bat    = 0.95;   % battery, round trip
eta_inv    = 0.94;   % inverter

% LiFePO4 battery, 16S2P
E_bat      = 28.7;   % nominal energy (kWh)
SOC_min    = 0.20;   % 80 % depth of discharge
SOC_init   = 0.80;   % state of charge at the start of the year
P_charge_max = 56*51.2/1000;   % maximum charging power (kW), 56 A

% Priority-based load shedding: SOC cut-off levels and reconnection hysteresis
thr_P4     = 0.35;   % air conditioning
thr_P3     = 0.30;   % deferrable appliances
thr_P2     = 0.25;   % comfort loads
thr_P1     = 0.20;   % inverter shutdown
hyst       = 0.05;

% Hourly load profile per priority level (W), 8.25 kWh/day
margin     = 1.0;    % 1.0 = estimated load ; 10/8.25 = design load
h = 0:23;
P1 = 50*ones(1,24) + 80*(h>=18 & h<23) + 750*(h==7);          % fridge, lighting, water pump
P2 = 50*(h>=8 & h<18) + 100*(h>=18 & h<23) + 500/24;         % computer, TV, misc.
P3 = 300*(h==10) + 500/24;                                   % washing machine, small appliances
P4 = 900*(h>=13 & h<17);                                     % air conditioning
profile = margin*[P1; P2; P3; P4]/1000;                      % kW, 4 rows x 24 h

% Values from the sizing report, printed next to the simulated ones
ref.P_mean = 783;    % W
ref.E_year = 5487;   % kWh/year

out_dir = 'results';
if ~exist(out_dir,'dir'), mkdir(out_dir); end

% Power curve (W) and Rayleigh probability density
P_curve  = @(v) (v>=v_cut_in & v<=v_rated).*k_P.*v.^3 + (v>v_rated & v<=v_cut_out).*P_rated;
rayleigh = @(v,vm) (pi*v/(2*vm^2)).*exp(-pi*v.^2/(4*vm^2));
gap      = @(sim,calc) 100*(sim - calc)/calc;

%% ---------------------------------------------------------------------
%  2. PART A : THEORETICAL ANNUAL PRODUCTION
%% ---------------------------------------------------------------------
v = linspace(0,40,40001);
P_mean_th = trapz(v, P_curve(v).*rayleigh(v,v_mean));         % W
E_ideal   = P_mean_th*8760/1000;                              % kWh/year
E_th      = E_ideal*f_corr;
share_hi  = trapz(v(v>v_rated), P_curve(v(v>v_rated)).*rayleigh(v(v>v_rated),v_mean))/P_mean_th;

fprintf('\n=== PART A: theoretical production (mean wind %.1f m/s) ===\n', v_mean);
fprintf('Mean power                 : %6.0f W        (sizing: %d W, %+.1f %%)\n', ...
        P_mean_th, ref.P_mean, gap(P_mean_th, ref.P_mean));
fprintf('Ideal energy               : %6.0f kWh/yr\n', E_ideal);
fprintf('Energy with factor %.1f     : %6.0f kWh/yr   (sizing: %d kWh/yr, %+.1f %%)\n', ...
        f_corr, E_th, ref.E_year, gap(E_th, ref.E_year));
fprintf('Share from winds > %d m/s  : %6.1f %%\n', v_rated, 100*share_hi);
fprintf('Capacity factor            : %6.3f\n', E_th/(P_rated/1000*8760));

figure('visible','off');
plot(v, P_curve(v)/1000, 'b', 'LineWidth', 1.5); hold on;
plot(v, rayleigh(v,v_mean)*10, 'r--', 'LineWidth', 1.2);
xlim([0 30]); ylim([0 3.4]); grid on;
xlabel('Wind speed (m/s)'); ylabel('P (kW)  /  f(v) x 10');
legend('Power curve', 'Rayleigh pdf (x10)', 'Location', 'northeast');
title(sprintf('Mean power: %.0f W', P_mean_th));
print('-dpng','-r150', fullfile(out_dir,'A_power_curve_rayleigh.png'));

%% ---------------------------------------------------------------------
%  3. PART B : HOURLY SIMULATION OVER ONE YEAR
%% ---------------------------------------------------------------------
N = 8760;
thresholds = [thr_P1 thr_P2 thr_P3 thr_P4];
wind = synthetic_wind(N, v_mean, phi_wind, breeze_amp, seed);
res  = simulate_year(wind, profile, P_curve, f_corr, eta_rect, eta_dcdc, eta_bat, eta_inv, ...
                     E_bat, SOC_min, SOC_init, P_charge_max, thresholds, hyst);

fprintf('\n=== PART B: hourly simulation over one year ===\n');
fprintf('Simulated mean wind               : %6.2f m/s\n', mean(wind));
fprintf('Energy at generator terminals     : %6.0f kWh/yr (sizing: %d kWh/yr, %+.1f %%)\n', ...
        res.E_gen, ref.E_year, gap(res.E_gen, ref.E_year));
fprintf('Load demand (AC)                  : %6.0f kWh/yr\n', res.E_dem);
fprintf('Load served (AC)                  : %6.0f kWh/yr\n', res.E_served);
fprintf('Energy sent to the dump load      : %6.0f kWh/yr (%.1f %% of production)\n', ...
        res.E_dump, 100*res.E_dump/res.E_gen);
fprintf('LPSP (unserved energy)            : %6.2f %%\n', 100*res.LPSP);
fprintf('Hours with at least one load shed : %6d h (%.1f %%)\n', res.h_shed, 100*res.h_shed/N);
fprintf('Hours without power (P1 shed)     : %6d h (%.1f %%)\n', res.h_dark, 100*res.h_dark/N);
fprintf('LPSP of essential loads (P1)      : %6.2f %%\n', 100*res.LPSP_P1);
fprintf('Minimum SOC                       : %6.1f %%\n', 100*min(res.SOC));

% Figure B1: full year
figure('visible','off');
subplot(3,1,1); plot(wind,'Color',[0.3 0.5 0.8]); ylabel('Wind (m/s)'); grid on; xlim([1 N]);
title('Hourly simulation over one year');
subplot(3,1,2); plot(res.P_bus_in,'Color',[0.2 0.6 0.3]); hold on; plot(res.P_dem_dc,'k');
ylabel('Power (kW)'); legend('Production at the bus','DC-side demand'); grid on; xlim([1 N]);
subplot(3,1,3); plot(100*res.SOC,'b'); hold on;
plot([1 N],100*[thr_P4 thr_P4],'--','Color',[0.8 0.4 0]);
plot([1 N],100*[thr_P1 thr_P1],'r--'); ylim([0 105]); xlim([1 N]);
ylabel('SOC (%)'); xlabel('Hour of the year'); grid on;
print('-dpng','-r150', fullfile(out_dir,'B1_full_year.png'));

% Figure B2: worst week (lowest SOC)
[~, i_min] = min(res.SOC);
i0 = max(1, i_min-120); i1 = min(N, i0+167); t = i0:i1;
figure('visible','off');
subplot(3,1,1); stairs(t, wind(t)); ylabel('Wind (m/s)'); grid on; xlim([i0 i1]);
title('Worst week of the year');
subplot(3,1,2); stairs(t, res.P_bus_in(t)); hold on; stairs(t, res.P_dem_dc(t));
bar(t, res.P_dump(t), 1, 'FaceColor', [0.95 0.65 0.2], 'EdgeColor', 'none');
ylabel('kW'); legend('Production at the bus','DC demand','Dump load'); grid on; xlim([i0 i1]);
subplot(3,1,3); plot(t, 100*res.SOC(t), 'b', 'LineWidth', 1.5); hold on;
for s = [thr_P4 thr_P3 thr_P2 thr_P1]
    plot([i0 i1], 100*[s s], '--', 'Color', [0.5 0.5 0.5]);
end
ylim([0 105]); ylabel('SOC (%)'); xlabel('Hour of the year'); grid on; xlim([i0 i1]);
print('-dpng','-r150', fullfile(out_dir,'B2_worst_week.png'));

% Figure B3: monthly balance
month_h = [31 28 31 30 31 30 31 31 30 31 30 31]*24;
last = cumsum(month_h); first = [1 last(1:end-1)+1];
E_m = zeros(12,3);
for m = 1:12
    k = first(m):last(m);
    E_m(m,:) = [sum(res.P_gen(k)) sum(res.P_served(k)) sum(res.P_dump(k))];
end
figure('visible','off');
bar(E_m); grid on; xlim([0.5 12.5]);
legend('Generator output','Load served','Dump load','Location','northoutside','Orientation','horizontal');
xlabel('Month'); ylabel('Energy (kWh)');
print('-dpng','-r150', fullfile(out_dir,'B3_monthly_balance.png'));

% Figure B4: histogram of the simulated wind against the Rayleigh pdf
figure('visible','off');
[n_h, x_h] = hist(wind, 0.5:1:25.5);
bar(x_h, n_h/sum(n_h), 1, 'FaceColor', [0.7 0.8 0.95]); hold on;
plot(v, rayleigh(v,v_mean), 'r', 'LineWidth', 1.5); xlim([0 25]); grid on;
xlabel('Wind speed (m/s)'); ylabel('Frequency');
legend('Simulated wind','Rayleigh pdf');
print('-dpng','-r150', fullfile(out_dir,'B4_wind_histogram.png'));

%% ---------------------------------------------------------------------
%  4. PART C : SENSITIVITY TO THE MEAN WIND SPEED
%% ---------------------------------------------------------------------
fprintf('\n=== PART C: sensitivity to the mean wind speed ===\n');
fprintf('  wind    P_mean(th)  E(th)    E_gen(sim)  dumped    LPSP     h w/o power\n');
for vm = [5 6 7]
    Pm = trapz(v, P_curve(v).*rayleigh(v,vm));
    wt = synthetic_wind(N, vm, phi_wind, breeze_amp, seed);
    r  = simulate_year(wt, profile, P_curve, f_corr, eta_rect, eta_dcdc, eta_bat, eta_inv, ...
                       E_bat, SOC_min, SOC_init, P_charge_max, thresholds, hyst);
    fprintf('  %d m/s  %6.0f W  %6.0f  %8.0f   %8.0f   %5.2f %%  %6d\n', ...
            vm, Pm, Pm*8.76*f_corr, r.E_gen, r.E_dump, 100*r.LPSP, r.h_dark);
end
fprintf('\nFigures saved in the "%s" folder.\n', out_dir);
