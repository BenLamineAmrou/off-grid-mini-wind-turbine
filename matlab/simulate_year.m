function r = simulate_year(wind, profile, P_curve, f_corr, eta_rect, eta_dcdc, eta_bat, eta_inv, ...
                           E_bat, SOC_min, SOC_init, P_charge_max, thresholds, hyst)
% SIMULATE_YEAR  Hour-by-hour energy balance of the off-grid system.
%
%   wind       : hourly wind series (m/s)
%   profile    : AC load per priority level (4 x 24, kW), rows P1 to P4
%   thresholds : [P1 P2 P3 P4] state-of-charge cut-off levels
%   hyst       : reconnection hysteresis (SOC)
%
% Energy flow: production reaches the DC bus and feeds the inverter first.
% The battery stores any surplus or covers any shortfall. When the battery
% is full, the surplus goes to the dump load.

N = numel(wind);
eta_c = sqrt(eta_bat);  eta_d = sqrt(eta_bat);      % one-way efficiencies
SOC = SOC_init;
shed = false(4,1);

r.SOC = zeros(N,1); r.P_gen = zeros(N,1); r.P_bus_in = zeros(N,1);
r.P_dem_dc = zeros(N,1); r.P_served = zeros(N,1); r.P_dump = zeros(N,1);
E_dem = 0; E_dem_P1 = 0; E_served_P1 = 0; h_shed = 0; h_dark = 0;

for k = 1:N
    h = mod(k-1, 24) + 1;
    dem = profile(:, h);
    E_dem = E_dem + sum(dem);  E_dem_P1 = E_dem_P1 + dem(1);

    % --- priority-based load shedding, with hysteresis
    for j = 1:4
        if SOC <= thresholds(j) + 1e-9
            shed(j) = true;
        elseif SOC >= thresholds(j) + hyst
            shed(j) = false;
        end
    end
    planned = sum(dem(~shed));

    % --- production
    P_gen = f_corr * P_curve(wind(k)) / 1000;          % kW at the generator terminals
    P_in  = P_gen * eta_rect * eta_dcdc;               % kW reaching the bus
    P_dc  = planned / eta_inv;                         % kW drawn from the bus
    balance = P_in - P_dc;
    dump = 0;

    if balance >= 0                                    % surplus: charge, then dump
        charge = min([balance, P_charge_max, (1 - SOC)*E_bat/eta_c]);
        SOC = SOC + charge*eta_c/E_bat;
        dump = balance - charge;
        served = planned;
    else                                               % shortfall: discharge
        need  = -balance;
        avail = (SOC - SOC_min) * E_bat * eta_d;
        if avail >= need
            SOC = SOC - need/eta_d/E_bat;
            served = planned;
        else
            SOC = SOC_min;
            served = (P_in + avail) * eta_inv;
        end
    end

    % --- indicators
    served_P1 = 0;
    if ~shed(1), served_P1 = min(dem(1), served); end
    E_served_P1 = E_served_P1 + served_P1;
    if any(shed) || served < planned - 1e-9, h_shed = h_shed + 1; end
    if served_P1 < dem(1) - 1e-9, h_dark = h_dark + 1; end

    r.SOC(k) = SOC; r.P_gen(k) = P_gen; r.P_bus_in(k) = P_in;
    r.P_dem_dc(k) = P_dc; r.P_served(k) = served; r.P_dump(k) = dump;
end

r.E_gen = sum(r.P_gen);  r.E_dem = E_dem;  r.E_served = sum(r.P_served);
r.E_dump = sum(r.P_dump);
r.LPSP = (E_dem - r.E_served) / E_dem;            % loss of power supply probability
r.LPSP_P1 = (E_dem_P1 - E_served_P1) / E_dem_P1;
r.h_shed = h_shed;  r.h_dark = h_dark;
end
