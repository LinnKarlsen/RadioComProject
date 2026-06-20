close all
clear all

%% Linn tinkering
hide_legend = true;

%% Consts
N_poly = 1;
plot_fit = 1;
print_svg = 0;
print_pdf = 1;
semilogy = 1;
if semilogy
    eps = 10^(-5);
else
    eps = 0;
end
plot_bound = 0;

folder = 'figures';
if ~exist(folder, 'dir')
    mkdir(folder)
end
set(groot, 'defaultTextInterpreter', 'latex');
set(groot, 'defaultAxesTickLabelInterpreter', 'latex');
set(groot, 'defaultLegendInterpreter', 'latex');
set(groot, 'defaultFigureUnits', 'normalized');
set(groot, 'defaultFigurePosition', [0.2, 0.2, 0.6, 0.6]);
%% Load Tables
M = load('Moholt.mat');
M = M.Moholt;
RF = load('RealfagEarly.mat');
RF = RF.RealfagEarly;
RFL = load('RealfagLate.mat');
RFL = RFL.RealfagLate;

disp(M.Properties.VariableNames)
disp(RF.Properties.VariableNames)
disp(RFL.Properties.VariableNames)

%% SNR Plots

M_SNR = M(M.FFT_comp == 1, :);
RF_SNR = RF(RF.FFT_comp == 1, :);

M       .BER    = M     .BER/100;
RF      .BER    = RF    .BER/100;
RFL     .BER    = RFL   .BER/100;
M_SNR   .BER    = M_SNR .BER/100;
RF_SNR  .BER    = RF_SNR.BER/100;
M       .PER    = M     .PER/100;
RF      .PER    = RF    .PER/100;
RFL     .PER    = RFL   .PER/100;
M_SNR   .PER    = M_SNR .PER/100;
RF_SNR  .PER    = RF_SNR.PER/100;
M       .PacketLoss    = M     .PacketLoss/100;
RF      .PacketLoss    = RF    .PacketLoss/100;
RFL     .PacketLoss    = RFL   .PacketLoss/100;
M_SNR   .PacketLoss    = M_SNR .PacketLoss/100;
RF_SNR  .PacketLoss    = RF_SNR.PacketLoss/100;

M.BER(M.BER == 0) = eps;
RF.BER(RF.BER == 0) = eps;
RFL.BER(RFL.BER == 0) = eps;
M_SNR.BER(M_SNR .BER == 0) = eps;
RF_SNR.BER(RF_SNR.BER == 0) = eps;
M.PER(M.PER == 0) = eps;
RF.PER(RF.PER == 0) = eps;
RFL.PER(RFL.PER == 0) = eps;
M_SNR.PER(M_SNR.PER == 0) = eps;
RF_SNR.PER(RF_SNR.PER == 0) = eps;
M.PacketLoss(M.PacketLoss == 0) = eps;
RF.PacketLoss(RF.PacketLoss == 0) = eps;
RFL.PacketLoss(RFL.PacketLoss == 0) = eps;
M_SNR.PacketLoss(M_SNR.PacketLoss == 0) = eps;
RF_SNR.PacketLoss(RF_SNR.PacketLoss == 0) = eps;


% SNR vs Distance
figure('Color','w')
hold on;
scatter(M_SNR.Distance,     M_SNR.SNR,  'filled', 'MarkerFaceColor', '#FF7D4A');
scatter(RF_SNR.Distance,    RF_SNR.SNR, 'filled', 'MarkerFaceColor', '#2B75FF');
scatter(RFL.Distance,       RFL.SNR,    'filled', 'MarkerFaceColor', '#3BF6CD');
if plot_fit
    plot(x(M_SNR.Distance),     y(M_SNR.Distance, M_SNR.SNR, N_poly),   Color='#FF7D4A', LineStyle='-', LineWidth=1)
    plot(x(RF_SNR.Distance(RF_SNR.Distance<35)),    y(RF_SNR.Distance(RF_SNR.Distance<35), RF_SNR.SNR(RF_SNR.Distance<35), N_poly), Color='#2B75FF', LineStyle='-', LineWidth=1)
    plot(x(RF_SNR.Distance(RF_SNR.Distance>=35)),    y(RF_SNR.Distance(RF_SNR.Distance>=35), RF_SNR.SNR(RF_SNR.Distance>=35), N_poly), Color='#2B75FF', LineStyle='-', LineWidth=1)
    plot(x(RFL.Distance),       y(RFL.Distance, RFL.SNR, N_poly),       Color='#3BF6CD', LineStyle='-', LineWidth=1)
end
xlabel('Distance (m)')
ylabel('SNR (dB)')
title('SNR vs Distance')
if ~hide_legend
    legend("Residential area", "Campus corridor (crowded)", "Campus corridor (empty)")
end
set(gca,'fontsize',18)
grid on
hold off;
if print_svg
    exportgraphics(gcf, fullfile(folder, 'dist_snr.svg'))
end
if print_pdf
    exportgraphics(gcf, fullfile(folder, 'dist_snr.pdf'), 'ContentType', 'vector')
end
% BER vs SNR
figure('Color','w')
hold on;
scatter(M_SNR.SNR,  M_SNR.BER,  'filled', 'MarkerFaceColor', '#FF7D4A');
scatter(RF_SNR.SNR, RF_SNR.BER, 'filled', 'MarkerFaceColor', '#2B75FF');
scatter(RFL.SNR,    RFL.BER,    'filled', 'MarkerFaceColor', '#3BF6CD');
if plot_fit
    plot(x(M_SNR.SNR),  y(M_SNR.SNR, M_SNR.BER, N_poly),    Color='#FF7D4A', LineStyle='-', LineWidth=1)
    plot(x(RF_SNR.SNR), y(RF_SNR.SNR, RF_SNR.BER, N_poly),  Color='#2B75FF', LineStyle='-', LineWidth=1)
    plot(x(RFL.SNR),    y(RFL.SNR, RFL.BER, N_poly),        Color='#3BF6CD', LineStyle='-', LineWidth=1)
end
xlabel('SNR (dB)')
ylabel('BER')
if semilogy
    yscale log
end
title('BER vs SNR')
if ~hide_legend
    legend("Residential area", "Campus corridor (crowded)", "Campus corridor (empty)")
end
set(gca,'fontsize',18)
grid on
hold off;
if print_svg
    exportgraphics(gcf, fullfile(folder, 'snr_ber.svg'))
end
if print_pdf
    exportgraphics(gcf, fullfile(folder, 'snr_ber.pdf'), 'ContentType', 'vector')
end

% BER vs Distance
figure('Color','w')
hold on;
scatter(M_SNR.Distance,     M_SNR.BER,  'filled', 'MarkerFaceColor', '#FF7D4A');
scatter(RF_SNR.Distance,    RF_SNR.BER, 'filled', 'MarkerFaceColor', '#2B75FF');
scatter(RFL.Distance,       RFL.BER,    'filled', 'MarkerFaceColor', '#3BF6CD');
if plot_fit
    plot(x(M_SNR.Distance),     y(M_SNR.Distance, M_SNR.BER, N_poly),   Color='#FF7D4A', LineStyle='-', LineWidth=1)
    plot(x(RF_SNR.Distance),    y(RF_SNR.Distance, RF_SNR.BER, N_poly), Color='#2B75FF', LineStyle='-', LineWidth=1)
    plot(x(RFL.Distance),       y(RFL.Distance, RFL.BER, N_poly),       Color='#3BF6CD', LineStyle='-', LineWidth=1)
end
xlabel('Distance (m)')
ylabel('BER')
if semilogy
    yscale log
end
title('BER vs Distance')
if ~hide_legend
    legend("Residential area", "Campus corridor (crowded)", "Campus corridor (empty)")
end
set(gca,'fontsize',18)
grid on
hold off;
if print_svg
    exportgraphics(gcf, fullfile(folder, 'dist_ber.svg'))
end
if print_pdf
    exportgraphics(gcf, fullfile(folder, 'dist_ber.pdf'), 'ContentType', 'vector')
end

% Packet Loss
figure('Color','w')
hold on;
scatter(M_SNR.Distance,     M_SNR.PacketLoss,   'filled', 'MarkerFaceColor', '#FF7D4A');
scatter(RF_SNR.Distance,    RF_SNR.PacketLoss,  'filled', 'MarkerFaceColor', '#2B75FF');
scatter(RFL.Distance,       RFL.PacketLoss,     'filled', 'MarkerFaceColor', '#3BF6CD');
if plot_fit
    plot(x(M_SNR.Distance),     y(M_SNR.Distance, M_SNR.PacketLoss, N_poly),    Color='#FF7D4A', LineStyle='-', LineWidth=1)
    plot(x(RF_SNR.Distance),    y(RF_SNR.Distance, RF_SNR.PacketLoss, N_poly),  Color='#2B75FF', LineStyle='-', LineWidth=1)
    plot(x(RFL.Distance),       y(RFL.Distance, RFL.PacketLoss, N_poly),        Color='#3BF6CD', LineStyle='-', LineWidth=1)
end
xlabel('Distance (m)')
ylabel('Packet Loss')
if semilogy
    yscale log
end
title('Packet Loss vs Distance')
if ~hide_legend
    legend("Residential area", "Campus corridor (crowded)", "Campus corridor (empty)")
end
set(gca,'fontsize',18)
grid on
hold off;
if print_svg
    exportgraphics(gcf, fullfile(folder, 'dist_pktlss.svg'))
end
if print_pdf
    exportgraphics(gcf, fullfile(folder, 'dist_pktlss.pdf'), 'ContentType', 'vector')
end

figure('Color','w')
hold on;
scatter(M_SNR.SNR,  M_SNR.PacketLoss,   'filled', 'MarkerFaceColor', '#FF7D4A');
scatter(RF_SNR.SNR, RF_SNR.PacketLoss,  'filled', 'MarkerFaceColor', '#2B75FF');
scatter(RFL.SNR,    RFL.PacketLoss,     'filled', 'MarkerFaceColor', '#3BF6CD');
if plot_fit
    plot(x(M_SNR.SNR),  y(M_SNR.SNR, M_SNR.PacketLoss, N_poly),     Color='#FF7D4A', LineStyle='-', LineWidth=1)
    plot(x(RF_SNR.SNR), y(RF_SNR.SNR, RF_SNR.PacketLoss, N_poly),   Color='#2B75FF', LineStyle='-', LineWidth=1)
    plot(x(RFL.SNR),    y(RFL.SNR, RFL.PacketLoss, N_poly),         Color='#3BF6CD', LineStyle='-', LineWidth=1)
end
xlabel('SNR (dB)')
ylabel('Packet Loss')
if semilogy
    yscale log
end
title('Packet Loss vs SNR')
legend("Residential area", "Campus corridor (crowded)", "Campus corridor (empty)")
set(gca,'fontsize',18)
grid on
hold off;
if print_svg
    exportgraphics(gcf, fullfile(folder, 'snr_pktlss.svg'))
end
if print_pdf
    exportgraphics(gcf, fullfile(folder, 'snr_pktlss.pdf'), 'ContentType', 'vector')
end

% PER
figure('Color','w')
hold on;
scatter(M_SNR.Distance, M_SNR.PER, 'filled', 'MarkerFaceColor', '#FF7D4A');
scatter(RF_SNR.Distance, RF_SNR.PER,'filled', 'MarkerFaceColor', '#2B75FF');
scatter(RFL.Distance, RFL.PER,'filled', 'MarkerFaceColor', '#3BF6CD');
if plot_fit
    plot(x(M_SNR.Distance), y(M_SNR.Distance, M_SNR.PER, N_poly), Color='#FF7D4A', LineStyle='-', LineWidth=1)
    plot(x(RF_SNR.Distance), y(RF_SNR.Distance, RF_SNR.PER, N_poly), Color='#2B75FF', LineStyle='-', LineWidth=1)
    plot(x(RFL.Distance), y(RFL.Distance, RFL.PER, N_poly), Color='#3BF6CD', LineStyle='-', LineWidth=1)
end
xlabel('Distance (m)')
ylabel('PER')
if semilogy
    yscale log
end
title('PER vs Distance')
if ~hide_legend
    legend("Residential area", "Campus corridor (crowded)", "Campus corridor (empty)")
end
set(gca,'fontsize',18)
grid on
hold off;
if print_svg
    exportgraphics(gcf, fullfile(folder, 'dist_per.svg'))
end
if print_pdf
    exportgraphics(gcf, fullfile(folder, 'dist_per.pdf'), 'ContentType', 'vector')
end

figure('Color','w')
hold on;
scatter(M_SNR.SNR, M_SNR.PER, 'filled', 'MarkerFaceColor', '#FF7D4A');
scatter(RF_SNR.SNR, RF_SNR.PER,'filled', 'MarkerFaceColor', '#2B75FF');
scatter(RFL.SNR, RFL.PER,'filled', 'MarkerFaceColor', '#3BF6CD');
if plot_fit
    plot(x(M_SNR.SNR), y(M_SNR.SNR, M_SNR.PER, N_poly), Color='#FF7D4A', LineStyle='-', LineWidth=1)
    plot(x(RF_SNR.SNR), y(RF_SNR.SNR, RF_SNR.PER, N_poly), Color='#2B75FF', LineStyle='-', LineWidth=1)
    plot(x(RFL.SNR), y(RFL.SNR, RFL.PER, N_poly), Color='#3BF6CD', LineStyle='-', LineWidth=1)
end
xlabel('SNR (dB)')
ylabel('PER')
if semilogy
    yscale log
end
title('PER vs SNR')
if ~false
    legend("Residential area", "Campus corridor (crowded)", "Campus corridor (empty)")
end
set(gca,'fontsize',18)
grid on
hold off;
if print_svg
    exportgraphics(gcf, fullfile(folder, 'snr_per.svg'))
end
if print_pdf
    exportgraphics(gcf, fullfile(folder, 'snr_per.pdf'), 'ContentType', 'vector')
end


%% FEC
figure('Color','w')

M_FEC = M(M.FFT_comp == 1 & M.FEC == 1, :);
M_no_FEC = M(M.FFT_comp == 1 & M.FEC == 0, :);
RF_FEC = RF(RF.FFT_comp == 1 & RF.FEC == 1, :);
RF_no_FEC = RF(RF.FFT_comp == 1 & RF.FEC == 0, :);

xmin = min([M_FEC.SNR; M_no_FEC.SNR; RF_FEC.SNR; RF_no_FEC.SNR]);
xmax = max([M_FEC.SNR; M_no_FEC.SNR; RF_FEC.SNR; RF_no_FEC.SNR]);
ymin = max(eps, min([M_FEC.BER; M_no_FEC.BER; RF_FEC.BER; RF_no_FEC.BER]));
ymax = max([M_FEC.BER; M_no_FEC.BER; RF_FEC.BER; RF_no_FEC.BER]);

%subplot(1,2,1)
% BER vs SNR (FEC)
hold on;
scatter(M_FEC.SNR, M_FEC.BER, 'filled','MarkerFaceColor', '#FF7D4A');
scatter(M_no_FEC.SNR, M_no_FEC.BER, 'filled','MarkerFaceColor', '#888888');
if plot_bound
    snr_dB = linspace(xmin, xmax, 100);
    snr_lin = 10.^(snr_dB/10);
    ber_max = qfunc(sqrt(2*snr_lin));
    mask = (ber_max >= ymin);
    snr_dB = snr_dB(mask);
    ber_max = ber_max(mask);
    plot(snr_dB, ber_max, Color='black',LineStyle='-',DisplayName='Channel bound')
end
if plot_fit
    plot(x(M_FEC.SNR), y(M_FEC.SNR, M_FEC.BER, N_poly), Color='#FF7D4A', LineStyle='-', LineWidth=1)
    plot(x(M_no_FEC.SNR), y(M_no_FEC.SNR, M_no_FEC.BER, N_poly), Color='#888888', LineStyle='-', LineWidth=1)
end
%title("BER vs SNR with and without FEC (Moholt)");
title("Residential area");
legend("with FEC", "without FEC",'fontsize',14);
set(gca,'fontsize',18)
xlabel("SNR (dB)")
ylabel("BER")
if semilogy
    yscale log
end
xlim([xmin, xmax]);
ylim([ymin, ymax]);
grid on;

%subplot(1,2,2)
figure('Color','w')
hold on;
scatter(RF_FEC.SNR, RF_FEC.BER, 'filled','MarkerFaceColor', '#2B75FF');
scatter(RF_no_FEC.SNR, RF_no_FEC.BER, 'filled','MarkerFaceColor', '#888888');
if plot_bound
    snr_dB = linspace(xmin, xmax, 100);
    snr_lin = 10.^(snr_dB/10);
    ber_max = qfunc(sqrt(2*snr_lin));
    mask = (ber_max >= ymin);
    snr_dB = snr_dB(mask);
    ber_max = ber_max(mask);
    plot(snr_dB, ber_max, Color='black',LineStyle='-',DisplayName='Channel bound')
end
if plot_fit
    plot(x(RF_FEC.SNR), y(RF_FEC.SNR, RF_FEC.BER, N_poly), Color='#2B75FF', LineStyle='-', LineWidth=1)
    plot(x(RF_no_FEC.SNR), y(RF_no_FEC.SNR, RF_no_FEC.BER, N_poly), Color='#888888', LineStyle='-', LineWidth=1)
end
%title("BER vs SNR with and without FEC (Realfag Building, Morning)");
title("Campus corridor (crowded)");
legend("with FEC", "without FEC",'fontsize',14);
set(gca,'fontsize',18)
xlabel("SNR (dB)")
ylabel("BER")
if semilogy
    yscale log
end
xlim([xmin, xmax]);
ylim([ymin, ymax]);
grid on;

%sgtitle("BER vs SNR with and without FEC")
set(gca,'fontsize',18)
if print_svg
    exportgraphics(gcf, fullfile(folder, 'snr_ber_FEC.svg'))
end
if print_pdf
    exportgraphics(gcf, fullfile(folder, 'snr_ber_FEC.pdf'), 'ContentType', 'vector')
end


%% Coarse Comp

figure('Color','w')
title("Impact of FFT-based Coarse Compensator on BER")

M_comp = M(M.FFT_comp == 1 & M.FEC == 1, :);
M_no_comp = M(M.FFT_comp == 0 & M.FEC == 1, :);
RF_comp = RF(RF.FFT_comp == 1 & RF.FEC == 1, :);
RF_no_comp = RF(RF.FFT_comp == 0 & RF.FEC == 1, :);

xmin = min([M_comp.SNR; M_no_comp.SNR; RF_comp.SNR; RF_no_comp.SNR]);
xmax = max([M_comp.SNR; M_no_comp.SNR; RF_comp.SNR; RF_no_comp.SNR]);
ymin = max(eps, min([M_comp.BER; M_no_comp.BER; RF_comp.BER; RF_no_comp.BER]));
ymax = max([M_comp.BER; M_no_comp.BER; RF_comp.BER; RF_no_comp.BER]);

% BER vs SNR (FFT comp)
%subplot(1,2,1)
hold on;
scatter(M_comp.SNR, M_comp.BER, 'filled','MarkerFaceColor', '#FF7D4A');
scatter(M_no_comp.SNR, M_no_comp.BER, 'filled','MarkerFaceColor', '#888888');
if plot_bound
    snr_dB = linspace(xmin, xmax, 100);
    snr_lin = 10.^(snr_dB/10);
    ber_max = qfunc(sqrt(2*snr_lin));
    mask = (ber_max >= ymin);
    snr_dB = snr_dB(mask);
    ber_max = ber_max(mask);
    plot(snr_dB, ber_max, Color='black',LineStyle='-',DisplayName='Channel bound')
end
if plot_fit
    plot(x(M_comp.SNR), y(M_comp.SNR, M_comp.BER, N_poly), Color='#FF7D4A', LineStyle='-', LineWidth=1)
    plot(x(M_no_comp.SNR), y(M_no_comp.SNR, M_no_comp.BER, N_poly), Color='#888888', LineStyle='-', LineWidth=1)
end
%title("BER vs SNR with and without FFT-based compensator (Moholt)");
title("Residential area");
legend("with FFT-based compensator", "without FFT-based compensator", 'fontsize', 14);
set(gca,'fontsize',18)
xlabel("SNR (dB)")
ylabel("BER")
if semilogy
    yscale log
end
xlim([xmin, xmax]);
ylim([ymin, ymax]);
grid on;

%subplot(1,2,2)
figure('Color','w')
hold on;
scatter(RF_comp.SNR, RF_comp.BER, 'filled','MarkerFaceColor', '#2B75FF');
scatter(RF_no_comp.SNR, RF_no_comp.BER, 'filled','MarkerFaceColor', '#888888');
if plot_bound
    snr_dB = linspace(xmin, xmax, 100);
    snr_lin = 10.^(snr_dB/10);
    ber_max = qfunc(sqrt(2*snr_lin));
    mask = (ber_max >= ymin);
    snr_dB = snr_dB(mask);
    ber_max = ber_max(mask);
    plot(snr_dB, ber_max, Color='black',LineStyle='-',DisplayName='Channel bound')
end
if plot_fit
    plot(x(RF_comp.SNR), y(RF_comp.SNR, RF_comp.BER, N_poly), Color='#2B75FF', LineStyle='-', LineWidth=1)
    plot(x(RF_no_comp.SNR), y(RF_no_comp.SNR, RF_no_comp.BER, N_poly), Color='#888888', LineStyle='-', LineWidth=1)
end
%title("BER vs SNR with and without FFT-based compensator (Realfag Building, Morning)");
title("Campus corridor (crowded)");
legend("with FFT-based compensator", "without FFT-based compensator", 'fontsize', 14);
set(gca,'fontsize',18)
xlabel("SNR (dB)")
ylabel("BER")
if semilogy
    yscale log
end
xlim([xmin, xmax]);
ylim([ymin, ymax]);
grid on;

%sgtitle("BER vs SNR with and without FFT-based compensator")
set(gca,'fontsize',18)
if print_svg
    exportgraphics(gcf, fullfile(folder, 'snr_ber_COMP.svg'))
end
if print_pdf
    exportgraphics(gcf, fullfile(folder, 'snr_ber_COMP.pdf'), 'ContentType', 'vector')
end


% Packet Loss vs SNR (FFT comp)
figure('Color','w')
xmin = min([M_comp.SNR; M_no_comp.SNR; RF_comp.SNR; RF_no_comp.SNR]);
xmax = max([M_comp.SNR; M_no_comp.SNR; RF_comp.SNR; RF_no_comp.SNR]);
ymin = max(eps, min([M_comp.PacketLoss; M_no_comp.PacketLoss; RF_comp.PacketLoss; RF_no_comp.PacketLoss]));
ymax = max([M_comp.PacketLoss; M_no_comp.PacketLoss; RF_comp.PacketLoss; RF_no_comp.PacketLoss]);

%subplot(1,2,1)
hold on;
scatter(M_comp.SNR, M_comp.PacketLoss, 'filled','MarkerFaceColor', '#FF7D4A');
scatter(M_no_comp.SNR, M_no_comp.PacketLoss, 'filled','MarkerFaceColor', '#888888');
if plot_fit
    plot(x(M_comp.SNR), y(M_comp.SNR, M_comp.PacketLoss, N_poly), Color='#FF7D4A', LineStyle='-', LineWidth=1)
    plot(x(M_no_comp.SNR), y(M_no_comp.SNR, M_no_comp.PacketLoss, N_poly), Color='#888888', LineStyle='-', LineWidth=1)
end
%title("Packet Loss vs SNR with and without FFT-based compensator (Moholt)");
title("Residential area");
legend("with FFT-based compensator", "without FFT-based compensator", 'fontsize',14);
set(gca,'fontsize',18)
xlabel("SNR (dB)")
ylabel("Packet Loss")
if semilogy
    yscale log
end
xlim([xmin, xmax]);
ylim([ymin, ymax]);
grid on;

figure('Color','w')
%subplot(1,2,2)
hold on;
scatter(RF_comp.SNR, RF_comp.PacketLoss, 'filled','MarkerFaceColor', '#2B75FF');
scatter(RF_no_comp.SNR, RF_no_comp.PacketLoss, 'filled','MarkerFaceColor', '#888888');
if plot_fit
    plot(x(RF_comp.SNR), y(RF_comp.SNR, RF_comp.PacketLoss, N_poly), Color='#2B75FF', LineStyle='-', LineWidth=1)
    plot(x(RF_no_comp.SNR), y(RF_no_comp.SNR, RF_no_comp.PacketLoss, N_poly), Color='#888888', LineStyle='-', LineWidth=1)
end
%title("Packet Loss vs SNR with and without FFT-based compensator (Realfag Building, Morning)");
title("Campus corridor (crowded)")
set(gca,'fontsize',18)
legend("with FFT-based compensator", "without FFT-based compensator", 'fontsize', 14);
xlabel("SNR (dB)")
ylabel("Packet Loss")
if semilogy
    yscale log
end
xlim([xmin, xmax]);
ylim([ymin, ymax]);
grid on;

% sgtitle("Packet Loss vs SNR with and without FFT-based compensator")
% set(gca,'fontsize',18)
% if print_svg
%     exportgraphics(gcf, fullfile(folder, 'snr_pktlss_COMP.svg'))
% end
% if print_pdf
%     exportgraphics(gcf, fullfile(folder, 'snr_pktlss_COMP.pdf'), 'ContentType', 'vector')
% end


function x_out = x(data_x)
    mask = isfinite(data_x);
    data_x = data_x(mask);
    x_out = linspace(min(data_x), max(data_x), 100);
end

function y_out = y(data_x, data_y, n)
    mask = isfinite(data_x) & isfinite(data_y);
    data_x = data_x(mask);
    data_y = data_y(mask);
    p = polyfit(data_x, data_y, n);
    y_out = polyval(p, x(data_x));
end

function [x y] = fitter(data_x, data_y, n)
    mask = isfinite(data_x) & isfinite(data_y);
    data_x = data_x(mask);
    data_y = data_y(mask);
    x = linspace(min(data_x), max(data_x), 100);
    p = polyfit(data_x, data_y, n);
    y = polyval(p, x(data_x));
end