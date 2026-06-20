close all
%rng("default"); 

sync_ = symbolSync(0.85);

R = 9600;
sps = 20;
Fs = R * sps; 
N = 64;
t = (0:N*sps-1)/Fs;

barker = upsample([+1; +1; +1; -1; -1; +1; -1], sps);

roll_off = 0.5;
span = 8;
rrc_filt = rcosdesign(roll_off, span, sps, "sqrt");
filtDelay = (span * sps) / 2; % RCC filter delay in samples

ber = [];

for k = 0:20
data_in = randi([0 1], N, 1);
data_mod = pskmod(data_in, 2);
data_tx = [barker; upsample(data_mod, sps)];

% TX filtering
data_filt = filter(rrc_filt, 1, data_tx);

% Delayed sequence
timeOffset = k; % Delay (in samples) added
rxDelayed = [zeros(timeOffset, 1); data_filt(1:end-timeOffset)];

% Add noise to the received signal
%rxDelayed = awgn(rxDelayed, 0, 'measured');

% Matched filtering of RX data
data_rx = filter(rrc_filt, 1, rxDelayed);
data_rx = data_rx/max(abs(data_rx));

samples = sync_.sync(data_rx, sps, barker, 0);
samples = real(samples);
samples(samples > 0) = 0;
samples(samples < 0) = 1;

data = samples(8:end);

ber = [ber, (sum(data ~= data_in)/length(data_in))*100];
end

figure
plot(ber)