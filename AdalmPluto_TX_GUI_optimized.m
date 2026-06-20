clear all;
close all;

%% SETTINGS

% DATA RATE
R = 20e3;

% MESSAGE FILES
fileNames = ["Abstract.txt", "WillowPtarmigan.txt", "MassiveMIMO.txt", "happiness.txt", "ahoj.txt", "ahoj1000.txt"];
folder = "txt_files";
contents = read_txt_files(folder, fileNames);

% ENCODING
coder = channelCoding(3/4, 7);
addr_tx = [1 0 1]; % tx addres 3 bit
addr_rx = [0 0 1 1]; % rx addres 4 bit
payload_length = 64;

% DSSS MODULATION
chips_per_symbol = 10;
samples_per_chip = 6;
preamble_chip_length = 63;
% Preamble PRN Sequence
pnSequence = comm.PNSequence('Polynomial',[6 1 0],'SamplesPerFrame', preamble_chip_length);
preamble_prn = pskmod(pnSequence()',2);
% Payload PRN Sequence
pn_gen = comm.PNSequence( ...
    'Polynomial', [11 2 0], ... 
    'SamplesPerFrame', payload_length*chips_per_symbol, ...
    'InitialConditions', ones(1,11));
payload_prn= pskmod(pn_gen()', 2);
% DSSS Object Initialization
dsss = custom_dsss(preamble_prn, payload_prn, chips_per_symbol, samples_per_chip, 64);

% RRC TRANSMIT FILTER
roll_off = 0.6;
span = 8;
filtDelay = (span * samples_per_chip) / 2;
rrc_filt = rcosdesign(roll_off, span, samples_per_chip, "sqrt");
sps = samples_per_chip * chips_per_symbol;

% PACKAGING
N_max = 256;
% packet length measure dummy
msg_length_max = N_max * 4;
packaging = packaging(N_max, coder, dsss, rrc_filt, filtDelay, samples_per_chip, 0, addr_tx, addr_rx);

%% SDR INITIALIZATION

disp('=== ADALM-Pluto Transmitter Setup ===');

% Prompt for Frequency
tx_freq = input('Enter Center Frequency in Hz [Default: 868e6]: ');
if isempty(tx_freq)
    tx_freq = 868e6;
end

% Prompt for Gain
tx_gain = input('Enter Tx Gain in dB (e.g., -30 to 0) [Default: -30]: ');
if isempty(tx_gain)
    tx_gain = -30;
end

% Pluto SDR transmitter object setup
tx = sdrtx('Pluto', 'RadioID', 'usb:0');
tx.CenterFrequency = tx_freq;                     
tx.BasebandSampleRate = R * sps;
tx.ShowAdvancedProperties = true;
tx.Gain = tx_gain;

disp('SDR Initialized successfully.');
disp(['Frequency: ', num2str(tx.CenterFrequency / 1e6), ' MHz']);
disp(['Gain: ', num2str(tx.Gain), ' dB']);
disp('-----------------------------------');


%% TX GUI

% Default number of repetitions and delay
rep = 1;
padding_delay = 4;
msg_delay = 3; %= 0.5;
fec_state = true;
measure_on = false;
if measure_on
    msg_delay = 0;
end

dummy_packet = packaging.prepare_packages('hola', measure_on, true);
packet_length = length(dummy_packet);
padding_length = floor( padding_delay / 1000 * tx.BasebandSampleRate);
datastream_length = 256 * (packet_length + padding_length);

disp("Use the following commands to modify configurations: -exit, -gain, -freq, -repeat, -delay");

% Interactive Messaging Loop
while true
    % Wait for user input
    msg_select_display(fileNames);
    user_msg = char(input('Type a message to transmit, or select one of the above: ', 's'));
    
    % Break the loop if the user wants to exit
    if strcmpi(user_msg, '-exit')
        break;
    elseif strcmpi(user_msg, '-gain')
        % Adjust the transmission gain based on user input
        new_gain = input('Enter new Tx Gain in dB: ');
        if ~isempty(new_gain)
            tx.Gain = new_gain;
            disp(['Gain updated to: ', num2str(tx.Gain), ' dB']);
            continue;
        end
    elseif strcmp(user_msg, '-freq')
        new_freq = input('Enter new Center Frequency in Hz: ');
        if ~isempty(new_freq)
            tx.CenterFrequency = new_freq;
            disp(['Frequency updated to: ', num2str(tx.CenterFrequency / 1e6), ' MHz']);
            continue;
        end
    elseif strcmp(user_msg, '-repeat')
        inp_rep = input('Enter number of repetitions: ');
        if ~isempty(rep)
            rep = inp_rep;
            disp(['Next message will be repeated: ', num2str(rep), ' times']);
            continue;
        end
    elseif strcmp(user_msg, '-delay')
        inp_delay = input('Enter delay between packets (ms): ');
        if ~isempty(padding_delay)
            padding_delay = inp_delay;
            delay_padding = complex(zeros(floor(padding_delay / 1000 * tx.BasebandSampleRate), 1));
            disp(['Delay set to: ', num2str(padding_delay), ' ms']);
            continue;
        end
    elseif strcmp(user_msg, '-rx_addr')
        new_addr = input('Enter new Rx Address (4 bits as array, e.g., [0 0 1 1]): ');
        if ~isempty(new_addr) && length(new_addr) == 4
            addr_rx = new_addr;
            disp(['Receiver address updated to: ', mat2str(addr_rx)]);
            continue;
        end
    elseif strcmp(user_msg, '-tx_addr')
        new_addr = input('Enter new Tx Address (3 bits as array, e.g., [1 0 1]): ');
        if ~isempty(new_addr) && length(new_addr) == 3
            addr_tx = new_addr;
            disp(['Transmitter address updated to: ', mat2str(addr_tx)]);
            continue;
        end
        elseif strcmp(user_msg, '-set_FEC')
        new_fec = input('Turn FEC on (1) or off (0): ');
        if ~isempty(new_fec) && isscalar(new_fec)
            fec_state = new_fec;
            disp(['FEC set to: ', mat2str(fec_state)]);
            continue;
        end
        elseif strcmp(user_msg, '-measure_mode')
            new_meas = input('Measurements mode on/off: ');
            measure_on = new_meas;
            continue;
        
    end
    
    % If user hits enter without typing, skip to next iteration
    if isempty(user_msg)
        continue;
    end

    % If the user chose a predefined message, we will select it
    predefined_msg = false;
    if ~isnan(str2double(user_msg))
        user_msg_select = int32(str2double(user_msg));
        if user_msg_select <= length(fileNames)
            tx_msg = char(contents(user_msg_select));
            predefined_msg = true;
        end            
    end

    % If the user did not choose a predefined message, we will use the inputed text
    if ~predefined_msg
        tx_msg = user_msg;
    end

    % Pad the message with spaces so its length is a multiple of 4 
    rem_chars = mod(length(tx_msg), 4);
    if rem_chars ~= 0
        tx_msg = [tx_msg, repmat(' ', 1, 4 - rem_chars)];
    end

    % Prepare for transmission
    packets = packaging.prepare_packages(tx_msg, measure_on, fec_state);
    datastream_list = packaging.generate_datastream(packets, datastream_length, packet_length, padding_length);

    %% Transmission

    disp("Transmitting datastreams, " + num2str(rep) + "...")

    for n = 1:rep

        disp("Repetition "+num2str(n))

        for h=1:height(datastream_list)

            underflow = tx(transpose(datastream_list(h, :)));

            if(underflow == 1)
                warning("Underflow detected")
            end

            pause(msg_delay);

        end
        
        disp('Message has been sent!')
        % Additional delay between repetitions
        pause(msg_delay);

    end

end

%% Release the SDR when done

disp('Ending transmission. Releasing SDR...');
release(tx);
disp('Done.');