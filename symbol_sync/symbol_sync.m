close all
%rng("default"); 
R = 9600;
sps = 20;
Fs = R * sps; 
N = 64;
t = (0:N*sps-1)/Fs; 
barker = upsample([+1; +1; +1; -1; -1; +1; -1], sps);
data_in = randi([0 1], N, 1);
data_mod = pskmod(data_in, 2);
data_tx = [barker; upsample(data_mod, sps)];

roll_off = 0.5;
span = 8;
rrc_filt = rcosdesign(roll_off, span, sps, "sqrt");
filtDelay = (span * sps) / 2; % RCC filter delay in samples

% TX filtering
data_filt = filter(rrc_filt, 1, data_tx);

% Delayed sequence
timeOffset = 0; % Delay (in samples) added
rxDelayed = [zeros(timeOffset, 1); data_filt(1:end-timeOffset)];

% Add noise to the received signal
%rxDelayed = awgn(rxDelayed, 0, 'measured');

% Matched filtering of RX data
%data_rx = filter(rrc_filt, 1, data_filt);
data_rx = filter(rrc_filt, 1, rxDelayed);
data_rx = data_rx/max(abs(data_rx));
%data_rx = data_rx/norm(data_rx);

%% Sync by corssx
%Create sync barker sequence with same shape as RX
% barker_filt = filter(rrc_filt, 1, filter(rrc_filt, 1, [barker; zeros(2*filtDelay, 1)]));
% barker_filt = barker_filt(2*filtDelay+1:2*filtDelay+length(barker));
% barker_filt = barker_filt/(max(abs(barker_filt)));
% Correlation sample sync
%[corr_out, lags_out] = xcorr(barker_filt, data_rx);
% [corr_max, lag] = max(corr_out);
% shift_lag = mod(length(data_rx)-length(barker_filt)-lag,10);
% figure
% subplot(2,1,1)
% plot(barker_filt)
% title("Shape of barker seq")
% subplot(2,1,2)
% stem(lags_out, corr_out)
% title("Output correlation")

%% Sync by match filtering
% Synchronization
%barker_flip = flipud(barker);
%barker_match = filter(barker_flip, 1, data_rx);
%[max_peak, peak_idx] = max(abs(barker_match));
barker_match = xcorr(barker, data_rx);
barker_match = real(barker_match) / max(abs(real(barker_match))); 
[max_peak, peak_idx] = findpeaks(barker_match, "MinPeakHeight", 0.85, "Annotate","peaks");
start_sampling = length(data_rx) - peak_idx(end); 

% Protože chceme synchronizovat 'sps', použijeme mod:
%shift_lag = mod(start_sampling, sps);

variance_last = 10;
lag_correction = 0;
% for k = -3:3
%     samples = data_rx(start_sampling + k : sps : start_sampling + k + sps).^2;
%     variance = var(samples);
%     if variance < variance_last
%         variance_last = variance; % Update variance_last with the current variance
%         lag_correction = k;
%     end
% end

shift_lag = mod(start_sampling + lag_correction, sps);

% 5. VZORKOVÁNÍ (Downsampling)
% Začneme od start_sampling a bereme každý sps-tý vzorek
data_sync = data_rx(shift_lag : sps : end);
figure('Color', 'w');
plot(real(data_rx), "-x", 'Color', [0.7 0.7 0.7]) % Příchozí signál (šedě)
hold on
% Vyznačení míst, kde synchronizátor bere vzorky
stem(shift_lag : sps : length(data_rx), real(data_sync), 'r', 'LineWidth', 1.5)

% Vykreslení korelační funkce pro kontrolu
plot(barker_match(1:length(data_rx)), 'b--', 'LineWidth', 1) 
hold on
stem(timeOffset+1 : sps : length(data_rx), real(data_rx(timeOffset+1 : sps : end)))

title("Synchronizace: Šedá=RX, Červená=Synchronizované vzorky, Modrá=Korelace")
legend("RX signál", "Vzorky po sync", "Korelační peak")

xline(start_sampling)
grid on


%shift_lag = 0;
% Picking up the right samples
%data_sync = downsample(data_rx(2*filtDelay+1:end), sps, shift_lag);

% For plot purposes, can be used as downsampling too
mask = nan(length(data_rx(2*filtDelay+1:end)), 1);
%mask(shift_lag+1:(sps):end) = 1;
mask(timeOffset+1:(sps):end) = 1;
% data_sync = data_rx(2*filtDelay+1:end).*mask;


%data_demod = pskdemod(data_sync(~isnan(data_sync)), 2);
data_demod = pskdemod(data_sync, 2);

figure
plot(real(data_rx(2*filtDelay+1:end)), "-x")
hold on
stem(real(data_rx(2*filtDelay+1:end)).*mask)
hold on
plot([zeros(shift_lag, 1); upsample(real(data_sync), sps)], "o")
hold on
%plot([nan(shift_lag-1, 1); barker_filt], "r--")
title("Sampling of incomming signal")
legend("incoming signal", "ideal sampling", "sampling after sync", "sync shape")

% --- Plots ---

figure('Color', 'w');

subplot(2,3,1)
stem(data_in(1:30), 'filled')
title('Vstupní bity (výřez)')
ylim([-0.2 1.2])

subplot(2,3,2)
stem(real(data_tx(1:(30*sps))), 'filled')
title('BPSK Symboly')
ylim([-1.5 1.5])

subplot(2,3,3)
impz(rrc_filt)
title('Impulsní odezva RRC')


subplot(2,3,4)
show_samples = real(data_tx);
show_samples(show_samples == 0) = nan; % to see only peeks
stem(t(1:100), show_samples(1:100), 'r', 'LineWidth', 1.5); 
hold on
plot(t(1:100), real(data_filt(filtDelay+1:filtDelay+100)), 'b', 'LineWidth', 1.5);
hold off
title('Zarovnaný TX signál (RRC)');
legend('Impulzy', 'Filtrováno');
grid on;

subplot(2,3,5)
plot(t(1:100), real(data_rx(2*filtDelay+1:2*filtDelay+100)), 'm'); %double filt delay
title('Zarovnaný RX signál (Matched)');
grid on;

subplot(2,3,6)
stem(data_demod, 'filled')
hold on
stem(pskdemod(downsample(data_tx,sps),2))
title('Demodulovaná data')
ylim([-0.5 1.5])


scatterplot(data_mod)

scatterplot(data_sync)
