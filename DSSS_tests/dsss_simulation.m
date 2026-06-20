%% Digital Transmit Signal Processing

% ENCODING

coder = channelCoding(3/4, 7);

addr_tx = [1 0 1 0 1 0 1 0];
addr_rx = [0 0 1 1 1 1 1 1];
msg = "hola";
preamble_L = 7;
packet = coder.code(preamble_L,addr_tx,addr_rx, msg, "text");

% BPSK MODULATION

data_bpsk_mod = pskmod(packet, 2);      % maps 0 -> 1 and 1 -> -1

% DSSS MODULATION

chip = [1 -1 1 -1];
chip_length = length(chip);
data_dsss_mod = filter(chip, 1, upsample(data_bpsk_mod, chip_length));
data_dsss_mod = data_dsss_mod(chip_length:end);

% RRC TRANSMIT FILTER

sps_rrc = 10;
roll_off = 0.5;
span = 8;
filtDelay = (span * sps_rrc) / 2;
rrc_filt = rcosdesign(roll_off, span, sps_rrc, "sqrt");
data_filt = filter(rrc_filt, 1, [complex(zeros(1, filtDelay)), upsample(data_dsss_mod, sps_rrc), complex(zeros(1, filtDelay))]);

% RECEPTION

sps = chip_length * sps_rrc;
chip_sps = sps/chip_length;

% RRC
rxSignal_filt = filter(rrc_filt, 1, data_filt);
gd_rrc = (span * chip_sps ) / 2;
rxSignal_filt = rxSignal_filt(gd_rrc+1:end);

% DSSS
rxSignal_filt = filter(fliplr(repelem(chip, chip_sps)), 1, rxSignal_filt);
gd_dsss = (length(chip) * floor( chip_sps )-1) / 2;
rxSignal_filt = rxSignal_filt(gd_dsss+1:end);

% Plot
figure;
stem(0:(length(rxSignal_filt)-1), rxSignal_filt)