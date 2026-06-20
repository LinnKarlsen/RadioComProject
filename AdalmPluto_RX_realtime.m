%% ADALM-PLUTO Receiver
close all
clear all

%% SDR and RX Settings

% Signal configurations
R = 20e3;      % Data rate
chips_per_symbol = 10;
spc = 4;  % Samples per chip
sps = chips_per_symbol * spc;
payload_length = 64;

% DSSS configuration
% Preamble PRN Sequence
pnSequence = comm.PNSequence('Polynomial',[6 1 0],'SamplesPerFrame', 63);
preamble_prn = pskmod(pnSequence()',2);
% Payload PRN Sequence
pn_gen = comm.PNSequence( ...
    'Polynomial', [11 2 0], ... 
    'SamplesPerFrame', 640, ...
    'InitialConditions', ones(1,11));
payload_prn= pskmod(pn_gen()', 2);

%payload_prn = pskmod([0 0 1 1 0 1 1 1 1 0 1 1 1 1 1 0 1 0 1 1 1 0 1 0 1 1 0 0 1 1 0 0 0 1 1 0 1 1 1 1 0 1 1 1 1 1 0 1 0 1 1 1 0 1 0 1 1 0 0 1 1 0 0 0], 2);
dsss = custom_dsss(preamble_prn, payload_prn, chips_per_symbol, spc, payload_length);

% SDR receiver settings
rx = sdrrx('Pluto');
rx.CenterFrequency = 868000000;      
rx.BasebandSampleRate = sps * R;
rx.GainSource = 'Manual' ;
rx.Gain = 70;

% Frame Length
concat_len = 1;
samples_per_packet = payload_length * sps + length(preamble_prn) * spc;
rx.SamplesPerFrame = 2^16 - concat_len*samples_per_packet;
SamplesPerFrame_after_conat = 2^16;

% RRC configuration
roll_off = 0.6;
rrc_span = 8;
rrc_filt = rcosdesign(roll_off, rrc_span, floor(spc), "sqrt");
gd_rrc = (rrc_span * spc ) / 2;

% Symbol Sync Configuration
peak_threshold = 0.8;
zero_treshold = 0.2;
symb_sync = symbolSync(peak_threshold, sps, chips_per_symbol, spc, preamble_prn, payload_length, samples_per_packet, rx.SamplesPerFrame, SamplesPerFrame_after_conat, gd_rrc, zero_treshold, rx.BasebandSampleRate);

% FFT-based Coarse Frequency Compensation
freqComp_initial = comm.CoarseFrequencyCompensator(Modulation="bpsk", SampleRate=rx.BasebandSampleRate, FrequencyResolution=1);
t_ext = (0:(rx.SamplesPerFrame + samples_per_packet*concat_len -1) ) / rx.BasebandSampleRate;

% Data-aided Phase and Frequency Correction (both Coarse and Fine)
carrierSync = carrierSync(R, chips_per_symbol, preamble_prn);

% Decoder
decoder = channelCoding(3/4, 7);

% Packet Concatenation
TX = msgReceiver(1, 1, 256);

%% Measurements

% Measurements will only work if TX transmits "ahoj1000.tex", with measure_on = true
measure_on = false;
% measure_on = input('Measurements on (1) or off (0 - default): ');
% if isempty(measure_on)
%    measure_on = false;
% end
noise_iter_total = 100;
n_cap_pckts = 1000;
measure = measurements(noise_iter_total, n_cap_pckts, payload_length);
set_fec = true;
if ~set_fec
    etalon = load('ahoj (1).mat').packet;
else
    etalon = load('packet.mat').packet;
end
fft_comp = true;

%% GUI Initialization

% Prompt for plot display
GUI_on = input('Plots on (1 - default) or off (0): ');
if isempty(GUI_on)
   GUI_on = true;
end
if GUI_on
    GUI = rxGUI(rx.SamplesPerFrame, rx.BasebandSampleRate, sps, payload_length, samples_per_packet);
end

%% RX and Signal Processing

disp('=== ADALM-Pluto RX ===');

msg = [];
frame_count = 0;
overflow_count = 0;
prev_rxSignal = [];
avg_pwr = 0;
payload_sym = [];
match = [];
peak_idx = [];
payload = [];
noise_ready = true;
snr = 0;
packet_mem = zeros(256, 48);

disp('Reception started. Ctrl+C to exit the program.');

% Main Loop
while true

    % 1. Signal reception
    [buffer, ~, ovf] = rx();
    if isempty(buffer)
        prev_rxSignal = [];
        disp("Empty buffer");
        continue;
    end
    rxSignal = double(buffer);

    % (Overflow measurement)
    if (ovf==1)
        overflow_count = overflow_count + 1;
        %fprintf("Overflow!");
    end
    frame_count = frame_count + 1;
    %fprintf('Overflow to frame ratio: %f\n', overflow_count / frame_count);

    %avg_pwr = avg_pwr + (rms(rxSignal)^2/length(rxSignal));
        
    if frame_count == 200
        frame_count = 0;
        overflow_count = 0;
        %disp(avg_pwr / 200)
        %avg_pwr = 0;
    end
    
    msg = [];
    msg_no_list = [];
    msg_flag_list = [];
        
    % 2. FFT-based Coarse Frequency Estimation
    if fft_comp
        [rxSignal_comp, estimate] = freqComp_initial(rxSignal);
        %fprintf('FFT-based Coarse Frequency Estimate: %.3f\n', estimate);
    end

    % 3. Frame Concatenation
    if ~isempty(prev_rxSignal) && (ovf == 0)
        rxSignal_ext = [prev_rxSignal; rxSignal];
        % Estimate is used to compensate for frequency in the extended buffer
        if fft_comp
            rxSignal_comp = transpose(exp(-2* pi * 1j * t_ext * estimate)) .* rxSignal_ext;
        end
        concat = true;
    else
        concat = false;
    end
    prev_rxSignal = rxSignal((end-samples_per_packet*concat_len+1):end);

    % 4. FFT-based Coarse Frequency Compensation, if estimate lies below threshold
    if fft_comp
        if abs(estimate)<4000
            rxSignal = rxSignal_comp;
            initial_coarse_freq_correction = true;
        else
            initial_coarse_freq_correction = false;
            %fprintf("FFT-based frequency estimate discarded");
        end
    else
        initial_coarse_freq_correction = false;
    end

    % 5. RRC Receive Filter
    rxSignal_filt = filter(rrc_filt, 1, rxSignal);
    rxSignal_filt = rxSignal_filt(gd_rrc+1:end);

    % 6. Frame and Symbol Sync
    [preamble_chips, payload_chips, payload, peak_idx, frg, ~, match] = symb_sync.sync(rxSignal_filt, concat, fft_comp);

    if ~(isempty(payload_chips))

        % 7. Data-aided Coarse Frequency Compensation
        [payload_chips_comp, preamble_chips_comp, estimate] = carrierSync.dataAidedSync_coarse(payload_chips, preamble_chips);
        % (if the estimate is close to the initial coarse estimate, we will assume that the initial coarse estimate was better)
        if (estimate>300)|(~initial_coarse_freq_correction)
            payload_chips = payload_chips_comp;
            preamble_chips = preamble_chips_comp;
            %disp("DataAided Coarse Freq: "+num2str(estimate));
        end

        % 8. Data-aided Phase Offset Correction
        [payload_chips, ~] = carrierSync.dataAidedSync_phase(payload_chips, preamble_chips);

        % 9. DSSS despreading
        payload_sym = dsss.despread(payload_chips);

        % 10. Data-aoded Fine Frequency Compensation
        fine_comp_necessary = carrierSync.comp_necessary(payload_sym, 0.45);
        if fine_comp_necessary
            [payload_sym, estimate] = carrierSync.dataAidedSync_fine(payload_sym);
            %disp("Fine Freq: "+num2str(estimate));
        end
        
        % (SNR Measurements)
        if measure_on
            snr = mean(measure.measure_snr(rxSignal,peak_idx, frg, 63*spc, payload_length*sps, 1));
        end

    else
        payload_sym = [];
    end

    % 11. BPSK Demodulation and Decoding
    if ~isempty(payload_sym)
        data_demod  = pskdemod(payload_sym, 2);
        for k=1:height(payload_sym)
            [~, ~, flag, msg_no, message] = decoder.decode(0, data_demod(k,:), 'text', set_fec);
            msg = [msg; message'];
            msg_no_list = [msg_no_list; bit2int(msg_no',8)];
            msg_flag_list = [msg_flag_list; flag];

            if measure_on
                %fprintf('Packet %d: %s, num packets: %d\n', k, message, measure.get_global_pck_counter());
                %packet_mem();
                packets = measure.catch_pckts(data_demod(k,:));
                if ~isempty(packets)
                    [ber, per] = measure.measure_error(etalon, packets);
                    fprintf('\nSNR: %f, BER: %f, PER %f, number of packages: %f\n', snr, ber, per, measure.get_global_pck_counter())
                    meas_results = [snr, ber, per];
                end
            else
                %disp("Packet "+num2str(k)+": "+message')
            end

        end
        
    end

    %------------------------- GUI Update -----------------------------


    [msg_concat, packet_error_flag, valid_cont] = TX.store_msgs(msg, msg_no_list, msg_flag_list);
    if ~isempty(msg_concat)
        if valid_cont
            disp(msg_concat)
        end
    end
    if (packet_error_flag == 1)
        %warning("Packet loss between frames detected")
    end

    if GUI_on
        GUI.update_power_spectral_density_plot(rxSignal);
        GUI.update_constellation(payload_sym);
        GUI.update_received_signal_plot(rxSignal);
        GUI.update_peak_detection_plot(match, peak_idx);
        GUI.update_eye_diagram(payload);
    end
    drawnow limitrate;
end