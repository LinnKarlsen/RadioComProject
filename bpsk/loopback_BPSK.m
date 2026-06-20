%% Example Loopback
clear all;
close all;

%% Setup PlutoSDR RX
rx = sdrrx('Pluto');
rx.CenterFrequency = 868e6;
rx.BasebandSampleRate = 1e6;
rx.GainSource = 'Manual';% 'AGC Slow Attack'; %'AGC Fast Attack'; %
rx.Gain = 0;
rx.ShowAdvancedProperties = true;

ch_size = 1e6;
rx.SamplesPerFrame = ch_size;

%% Setup PlutoSDR TX
tx = sdrtx('Pluto');
tx.CenterFrequency = 868e6;
tx.BasebandSampleRate = 1e6;
tx.ShowAdvancedProperties = true;
tx.Gain = 0;


%% BPSK
symbolsPerPackage = 13;
symbolDuration = 1/(1e3); % in seconds
samplesPerPackage = int32(tx.BasebandSampleRate*symbolDuration);
samplesPerSymbol = int32(samplesPerPackage/symbolsPerPackage);

signalShape = ones(samplesPerSymbol, 1)+0.001*1i*ones(samplesPerSymbol, 1);
matchedFilter = conj(signalShape(end:-1:1));
modem = BPSK(signalShape, matchedFilter, samplesPerSymbol, samplesPerSymbol);


%% TX PlutoSDR
data1 = sign(randn(32, 1));
data2 = sign(randn(32, 1));
% sync = [+1 +1 +1 +1 +1 -1 -1 +1 +1 -1 +1 -1 +1]'; % Barker 13
sync = [-1 -1 -1 -1 1 -1 1 -1 1 1 1 -1 1 1 -1 -1 -1 1 1 1 1 1 -1 -1 1 1 -1 1 -1 -1 1]'; % MLS with 31bit
packet = [sync; data1; data2];
packet = [packet; zeros(size(packet))];
sig = modem.modulate(packet);
SNR = -15;
% sig = awgn(sig, SNR, 'measured');
tx.transmitRepeat(sig);

%% RX PlutoSDR
frames = 10;
cap = zeros(ch_size*frames,1);
prev = 0;
for frame = 1:frames
    % Call radio
    o = rx();
    % Save data
    indx = (frame-1)*ch_size+1 : frame*ch_size;
    cap(indx) = o;
    % Info
    s = sprintf('Frame %d of %d',frame,frames);
    fprintf(repmat('\b',1,prev));fprintf(s);prev = length(s);
end
fprintf('\n');

len_packet_signal = length(kron(packet(end:-1:1),modem.matchedFilter));
len_sync_signal = length(kron(sync(end:-1:1),modem.matchedFilter));
filter_out = conv(cap, kron(sync(end:-1:1),modem.matchedFilter));
[hightOfPeaks, locationOfPeaks] = findpeaks(abs(filter_out(len_sync_signal:end)),1:length(filter_out(len_sync_signal:end)) ...
    , "SortStr","ascend" ...
    , "MinPeakDistance", 0.75*len_packet_signal ...
    , "MinPeakProminence", 1/(length(sync)+1)*max(abs(filter_out)) ...%-14dB (Barker 5 sideloabs)
    );

distBetweenPeaks = diff(sort(locationOfPeaks));
distBetweenPeaks = median(distBetweenPeaks);
% cap = cap(int32(locationOfPeaks(n)-distBetweenPeaks/2):1:int32(locationOfPeaks(n)+distBetweenPeaks/2));

n = 7;

demod_data = modem.demodulate(cap(int32(locationOfPeaks(n):int32(locationOfPeaks(n)+distBetweenPeaks/2))));
demod_data = demod_data/(abs(max(demod_data)));

correction_factor = conj(max(conv(demod_data, conj(sync(end:-1:1)))));

reconstracted_data = sign(real(demod_data*correction_factor));


%% Plot
figure
hold on
t = 1:length(cap); %1/Fs:1/Fs:frames*ch_size/Fs;
plot(t, real(cap*conj(cap(locationOfPeaks(n)))))
plot(t, imag(cap*conj(cap(locationOfPeaks(n)))))
% plot(t,  abs(cap))
stem(locationOfPeaks, abs(cap(int32(locationOfPeaks))));
xlabel('Sample');
ylabel('Amplitude');
% xlim([t(1) t(3*len_packet_signal)])
xlim([int32(locationOfPeaks(n)-distBetweenPeaks*0.01), int32(locationOfPeaks(n)+distBetweenPeaks*0.51)])

figure
hold on
t = 1:length(filter_out); %1/Fs:1/Fs:frames*ch_size/Fs;
% plot(t, real(filter_out))
% plot(t, imag(filter_out))
plot(t,  20*log10(abs(filter_out))-max(20*log10(hightOfPeaks)))
stem(int32(locationOfPeaks)+len_sync_signal-1, 20*log10(hightOfPeaks)-max(20*log10(hightOfPeaks)));
xlabel('Sample');
ylabel('Amplitude');
% xlim([t(1) t(3*len_packet_signal)])
xlim([int32(locationOfPeaks(n)-distBetweenPeaks/2), int32(locationOfPeaks(n)+distBetweenPeaks)])

% % f = -ceil(Fs/2)+1:1:+ceil(Fs/2);
% spectrum = fftshift(fft(cap));
% f = -ceil(length(spectrum)/2)+1:1:+ceil(length(spectrum)/2);
% 
% figure
% plot(f,real(spectrum), f, imag(spectrum));
% xlabel('Sample');
% ylabel('Amplitude');
% 
% figure
% % f = -ceil(Fs/2)+1:1:+ceil(Fs/2);
% plot(f,10*log10(abs(spectrum).^2)-max(10*log10(abs(spectrum).^2)));
% xlabel('Sample');
% ylabel('Amplitude');

figure
scatter(real(demod_data), imag(demod_data))
axis([-1.25 1.25 -1.25 1.25])

figure
hold on
plot(abs(real(demod_data)))
plot(abs(imag(demod_data)))

figure
plot(angle(demod_data))

figure
hold on
stem(packet(1:length(reconstracted_data)))
stem(reconstracted_data)
if any(packet(1:length(reconstracted_data)) ~= reconstracted_data)
    packet(1:length(reconstracted_data)) == reconstracted_data
end


