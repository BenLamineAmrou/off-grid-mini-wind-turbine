function wind = synthetic_wind(N, v_mean, phi, breeze_amp, seed)
% SYNTHETIC_WIND  Hourly wind-speed series with a Rayleigh distribution,
% hour-to-hour persistence and an afternoon sea breeze.
%
%   N          : number of hours
%   v_mean     : target mean speed (m/s)
%   phi        : hour-to-hour correlation of the wind components (0 to 1)
%   breeze_amp : relative amplitude of the daily cycle (peak around 3 pm)
%   seed       : random seed, so results are reproducible
%
% The magnitude of a 2-D vector whose components are independent Gaussian
% variables follows a Rayleigh distribution. Each component is an AR(1)
% process, which gives the wind its persistence.

if exist('rng') %#ok<EXIST>
    rng(seed);
else
    randn('state', seed); %#ok<RAND>
end

x = zeros(N,1); y = zeros(N,1);
x(1) = randn; y(1) = randn;
a = sqrt(1 - phi^2);
for k = 2:N
    x(k) = phi*x(k-1) + a*randn;
    y(k) = phi*y(k-1) + a*randn;
end

wind = sqrt(x.^2 + y.^2);
hour = mod((0:N-1)', 24);
wind = wind .* (1 + breeze_amp*sin(2*pi*(hour - 9)/24));
wind = wind * v_mean / mean(wind);      % exact mean
end
