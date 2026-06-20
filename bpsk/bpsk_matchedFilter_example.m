clear all
close all

%% TX (BPSK)
samplePerSymbol = 1e1; %length of each symbol
waveform = ones(samplePerSymbol, 1) + 1e-3i*ones(samplePerSymbol, 1); % rectpuls with littly imag-part for complex channel
waveform = waveform / sqrt(mean(abs(waveform).^2)); %normalizing
data = [1 1 1 1 -1 -1 -1 -1 1 1 1 -1 -1 -1 1 1 -1 -1 1 -1 1 -1]'; % sign(randn(10, 1)); % random bpsk data
basebandTXSequence = kron(data, waveform); % kronecker product for making bpsk sequence

%% Channel (baseband)
SNR = 10; %dB
channel = comm.AWGNChannel(NoiseMethod="Signal to noise ratio (SNR)",SNR=SNR);
basebandRXSequence = channel(basebandTXSequence); % adds noise

%% RX (matched filter)
matchedFilter = conj(waveform(end:-1:1)); % makes matched filter from original waveform
mfilterOut = conv(basebandRXSequence, matchedFilter); % filters with matched filter
restoredData = downsample(mfilterOut, length(waveform)); % takes the peaks of each symbol after filtering
restoredData = restoredData(2:end); % discards first sample (allways 0)
normalizedData = restoredData / mean(abs(restoredData));

%% RX (integrate and dump)
intdump(basebandRXSequence, samplePerSymbol);

%% Plots
eyediagram(...
    basebandRXSequence(samplePerSymbol/2:end-samplePerSymbol/2), ...
    samplePerSymbol)

figure
title("Constellation")
hold on
scatter(real(data), imag(data), 'x')
scatter(real(normalizedData), imag(normalizedData))
axis([-2 2 -2 2])
legend("data", "restored data")

%{
figure
title("Data vs restored")
hold on
stem((1:length(data))*samplePerSymbol, data, 'filled'); %, 'x');
stem((1:length(normalizedData))*samplePerSymbol, real(normalizedData))
stem((1:length(normalizedData))*samplePerSymbol, imag(normalizedData))
stem((1:length(normalizedData))*samplePerSymbol, real(intdump(basebandRXSequence, samplePerSymbol)))
stem((1:length(normalizedData))*samplePerSymbol, imag(intdump(basebandRXSequence, samplePerSymbol)))
legend("data", "real(restored data)", "imag(restored data)")
%}

%{
figure
title("original signal")
hold on
stem(1:length(basebandRXSequence), real(basebandRXSequence))
stem(1:length(basebandRXSequence), imag(basebandRXSequence))
legend("real(basebandRXSignal)", "imag(basebandRXSignal)")
%}

%{
figure
title("filtered signal")
hold on
stem(1:length(mfilterOut), real(mfilterOut))
stem(1:length(mfilterOut), imag(mfilterOut))
legend("real(mfilterOut)", "imag(mfilterOut)")
%}

% %{
% x_min = min([(1:length(data)), (1:length(restoredData))*samplePerSymbol, (1:length(normalizedData))*samplePerSymbol, (1:length(basebandRXSequence)), (1:length(mfilterOut))]); 
% x_max = max([(1:length(data)), (1:length(restoredData))*samplePerSymbol, (1:length(normalizedData))*samplePerSymbol, (1:length(basebandRXSequence)), (1:length(mfilterOut))]);
% y_min = min([real(data), real(restoredData), real(normalizedData), real(intdump(basebandRXSequence, samplePerSymbol)), real(basebandRXSequence), real(basebandRXSequence), real(mfilterOut), ...
%              imag(data), imag(restoredData), imag(normalizedData), imag(intdump(basebandRXSequence, samplePerSymbol)), imag(basebandRXSequence), imag(basebandRXSequence), imag(mfilterOut)]);
% y_max = max([real(data), real(restoredData), real(normalizedData), real(intdump(basebandRXSequence, samplePerSymbol)), real(basebandRXSequence), real(basebandRXSequence), real(mfilterOut), ...
%              imag(data), imag(restoredData), imag(normalizedData), imag(intdump(basebandRXSequence, samplePerSymbol)), imag(basebandRXSequence), imag(basebandRXSequence), imag(mfilterOut)]);
x_min = 1;
x_max = 230;
y_min = -15;
y_max = 15;
figure
% subplot(2, 1, 1)
title("real")
hold on
stem((1:length(data))*samplePerSymbol, real(data), 'filled')
stem((1:length(restoredData))*samplePerSymbol, real(restoredData))
stem((1:length(normalizedData))*samplePerSymbol, real(normalizedData))
stem((1:length(normalizedData))*samplePerSymbol, real(intdump(basebandRXSequence, samplePerSymbol)))
stem(1:length(basebandRXSequence), real(basebandRXSequence))
stem((1:length(mfilterOut)), real(mfilterOut))
legend("data", "restored", "normalized", "intdump", "basebandRX", "mfilter")
legend('Location', 'northeast')
axis([x_min x_max y_min y_max])

figure
% subplot(2, 1, 2)
title("imag")
hold on
stem((1:length(data))*samplePerSymbol, imag(data), 'filled')
stem((1:length(restoredData))*samplePerSymbol, imag(restoredData))
stem((1:length(normalizedData))*samplePerSymbol, imag(normalizedData))
stem((1:length(normalizedData))*samplePerSymbol, imag(intdump(basebandRXSequence, samplePerSymbol)))
stem(1:length(basebandRXSequence), imag(basebandRXSequence))
stem((1:length(mfilterOut)), imag(mfilterOut))
axis([x_min x_max y_min y_max])
%}