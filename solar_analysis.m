%% ME 401 - Rooftop Solar Analysis, Commons Climbing Gym (Boise, ID)
% Compares: (1) grid only, (2) full solar reliance, (3) winter-peak reliance
% Follows Catlin_PseudoCode.pdf. Storage and maintenance are zeroed for now.
clear; clc; close all;

%% ---------------- INPUTS ----------------
months = {'Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'};

% Sun angle (deg) -> monthly efficiency factor
sunAngle = [26.5 35.4 46.2 58.2 66.7 70.0 67.0 58.4 46.4 34.8 26.2 23.2];
eff      = sind(sunAngle);

% Cost / panel data
costPerWatt   = 3.50;        % $/W total installed (EnergySage)
panelWatts    = 440;         % W per panel
panelArea     = 21.49;       % ft^2 per panel
panelDensity  = panelWatts/panelArea;   % W/ft^2  (~20.47)
costPerSqft   = costPerWatt*panelDensity;   % installed $/ft^2
sunHours = [109.3 151.9 238.6 281.4 335.5 351.6 399.8 358.8 303.6 238.1 119.6 105.2];  % mean hours of sunshine, Jan-Dec (NOAA), which equals kWh per kW installed per month
kWhPerSqft    = (panelDensity/1000).*sunHours.*eff;   % monthly kWh produced per ft^2 (efficiency loss from sun angle included)
roofArea      = 40*110;      % ft^2 usable roof (satellite estimate)

% Load data (monthly)
kWbilled = [14 14 15 24 30 30 36 36 34 31 13 13];                 % kW
kWhMonth = [6600 7240 6760 6400 6840 8400 11520 12920 10960 7840 4240 5760];
billUSD  = [564.15 610.98 592.66 645.31 717.77 847.28 1136.09 1217.14 1079.38 832.70 414.19 499.50];
billkWh = [353.45 383.68 358.24 339.16 362.48 462.34 659.21 739.32 627.18 444.58 229.28 311.47];

% Area of solar panel needed each month to cover that months load
areaNeeded = kWhMonth ./ kWhPerSqft;
minArea = min(areaNeeded);
maxArea = max(areaNeeded);
% Storage / labor / maintenance (placeholders; installed $/W already includes labor)
costLabor       = 0;         % $ (extra labor beyond installed $/W)
costStorage     = 0;         % $ (no battery for now)
maintPerYear    = 0;         % $/yr (not modeled yet)

% Emissions and incentives
gridCO2   = 0.2882;           % kg CO2 per kWh (IdahoPower)
taxCredit = 0.30;            % federal ITC fraction of expenditure (solar + storage)

% Analysis horizon for cumulative cost comparison
years = 25;

%% ---------------- DERIVED QUANTITIES ----------------
annualkWh  = sum(kWhMonth);
annualBill = sum(billUSD);
annualkWhBill = sum(billkWh);



%% ---------------- SCENARIOS ----------------
solarArea = [0, minArea, maxArea];
names = {'Grid only','Min-area solar','Max-area solar'};

% Monthly PV production for each scenario (3 x 12)
solarMonth = solarArea.' .* kWhPerSqft;

% Fraction of each month's load coming from the grid
gridReliance = max(1 - solarMonth ./ kWhMonth, 0);

% Monthly bill savings from solar
monthlySavings = min(billkWh, (solarMonth ./ kWhMonth) .* billkWh);

% Annual energy cost and savings
annualEnergyCost = annualBill - sum(monthlySavings, 2);   % 3x1
annualSavings = sum(monthlySavings, 2);            % 3x1

% Size, cost, and payback
grossCost = solarArea * costPerSqft;
credit = taxCredit * grossCost;
netCost = grossCost - credit;

systemkW = solarArea * panelDensity / 1000;
panels = ceil(solarArea / panelArea);

payback = netCost.' ./ annualSavings;
payback(1) = NaN;

% Emissions
emissionsGrid = sum(kWhMonth .* gridReliance, 2) * gridCO2;
emissionsSaved = annualkWh * gridCO2 - emissionsGrid;

%% ---------------- OUTPUT ----------------
fprintf('\n=== Commons Climbing Gym Solar Analysis ===\n');
fprintf('Annual use: %.0f kWh | Annual bill: $%.2f | Grid CO2: %.0f kg/yr\n', ...
    annualkWh, annualBill, annualkWh * gridCO2);
fprintf('Panel yield average: %.3f kWh/ft^2/month | Install: $%.2f/ft^2\n', ...
    mean(kWhPerSqft), costPerSqft);
fprintf('Area range: min = %.0f ft^2, max = %.0f ft^2\n\n', minArea, maxArea);

T = table(solarArea', systemkW', panels', grossCost', netCost', ...
    annualEnergyCost, annualSavings, payback, emissionsGrid, emissionsSaved, ...
    'VariableNames', {'Area_ft2','System_kW','Panels','GrossCost','NetCost', ...
    'AnnualEnergyCost','AnnualSavings','PaybackYrs','GridCO2_kg','CO2Saved_kg'}, ...
    'RowNames', names');
disp(T);

monthlyT = array2table([kWhMonth; solarMonth(2,:); solarMonth(3,:); ...
    gridReliance(2,:); gridReliance(3,:)], ...
    'VariableNames', months, ...
    'RowNames', {'Load_kWh','SolarMinArea_kWh','SolarMaxArea_kWh', ...
    'GridRelianceMinArea','GridRelianceMaxArea'});
disp(monthlyT);

%% ---------------- PLOTS ----------------
figure('Name','Solar Analysis Plots','Position',[100 100 1200 800]);
tiledlayout(2,2,'Padding','compact','TileSpacing','compact');

% 1) Monthly load vs solar production
nexttile;
plot(1:12, [kWhMonth; solarMonth(2,:); solarMonth(3,:)].', 'LineWidth', 1.8);
xlim([1 12]);
xticks(1:12);
xticklabels(months);
xlabel('Month');
ylabel('kWh');
title('Monthly load vs solar production');
legend({'Load','Min-area solar','Max-area solar'}, 'Location','northwest');
grid on;

% 2) Monthly grid reliance
nexttile;
plot(1:12, gridReliance(2,:).', 'LineWidth', 1.8, 'Color', [1.0 0.5 0.0]);
hold on;
plot(1:12, gridReliance(3,:).', 'LineWidth', 1.8, 'Color', [1.0 1.0 0.0]);
hold off;
xlim([1 12]);
xticks(1:12);
xticklabels(months);
xlabel('Month');
ylabel('Grid fraction');
title('Fraction of load from grid');
ylim([0 1]);
legend({'Min-area solar','Max-area solar'}, 'Location','southwest');
grid on;


% 3) Total gain over time
nexttile;
yearsVec = 0:30;
totalGain = annualSavings(:) * yearsVec - netCost(:);

plot(yearsVec, totalGain.', 'LineWidth', 1.8);
xlim([0 30]);
xlabel('Years');
ylabel('Net gain ($)');
title('Total gain over time');
legend(names, 'Location','northwest');
grid on;


% 4) Annual emissions comparison
nexttile;
bar(categorical(names), [emissionsGrid(:) emissionsSaved(:)]/1000, 'grouped');
ylabel('kg CO_2 / yr (1000s)');
title('Annual emissions');
legend({'Remaining grid emissions','Avoided emissions'}, 'Location','northwest');
grid on;
