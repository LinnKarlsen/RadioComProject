classdef packaging
    
    properties

        % Packaging settings
        N_max;

        % Objects from other classes
        coder;
        dsss;
        rrc_filt;
        filtDelay;

        % Radio settings
        samples_per_chip;
        preamble_L;
        addr_tx;
        addr_rx;
   
    end
    
    methods

        % Constructor for symbolSync class
        function obj = packaging(N_max, coder, dsss, rrc_filt, filtDelay, samples_per_chip, preamble_L, addr_tx, addr_rx)
            obj.N_max = N_max;
            obj.coder = coder;
            obj.dsss = dsss;
            obj.rrc_filt = rrc_filt;
            obj.filtDelay = filtDelay;
            obj.samples_per_chip = samples_per_chip;
            obj.preamble_L = preamble_L;
            obj.addr_tx = addr_tx;
            obj.addr_rx = addr_rx;
        end

        function packets = prepare_packages(obj, tx_msg, numbering_off, set_fec)
        
            % Calculate the number of packets to be sent
            msg_len = strlength(tx_msg); 
            disp(['  -- Number of packets to be sent: ', num2str(msg_len/4)]);

            msg_no = 0;
            flag = 0;
        
            packets = [];
        
            % Separate the message in 4-character chunks
            for k = 1:4:msg_len
        
                chunk = tx_msg(k:k+3);
                if k == msg_len-3 || msg_no == obj.N_max-1
                    flag = 1;
                    disp('end flag')
                end
        
                % Encode
                if numbering_off
                    msg_no = 170;
                    flag = 1;
                end
                packet = obj.coder.code(obj.preamble_L, obj.addr_tx, obj.addr_rx, flag, int2bit(msg_no, 8)', chunk, "text", set_fec);

                % Increment packet counter and wrap around back to 0 if it hits 256
                if flag == 1 && k < msg_len
                    flag = 0;
                end
                msg_no = mod(msg_no + 1, obj.N_max);
        
                % BPSK MODULATION
                data_mod = pskmod(packet, 2);
                packet_spread = obj.dsss.spread(data_mod);
                data_tx = upsample(packet_spread, obj.samples_per_chip);
        
                % RRC TRANSMIT FILTER
                data_filt = filter(obj.rrc_filt, 1, [complex(zeros(1, obj.filtDelay)), data_tx, complex(zeros(1, obj.filtDelay))]);

                % Store data_filt
                packets = [packets; data_filt];
        
                % Calculate the correct ID for the display log (account for wrap-around)
                display_id = mod(msg_no - 1, obj.N_max);
                disp(['  -> Processed chunk: ''', chunk, ''' (Msg No: ', num2str(display_id), ')']);
                
            end
        
        end

        function datastream_list = generate_datastream(obj, packets, datastream_length, packet_length, padding_length)

            datastream_list_length = floor(size(packets, 1)/256)+1;

            disp(num2str(height(packets)) + " packets generated, " + num2str(datastream_list_length) + " datastreams required")
        
            disp("Generating datastreams...")
        
            datastream_list = zeros(datastream_list_length, datastream_length);
        
            L = packet_length + padding_length;
        
            for k = 1:height(packets)
        
                ds_row = floor((k-1)/256) + 1;
            
                col_pos = mod(k-1, 256);   % position within row (0–255)
            
                start_idx = col_pos * L + 1;
                end_idx   = start_idx + packet_length - 1;
            
                datastream_list(ds_row, start_idx:end_idx) = packets(k, :);
            
            end
        end



    end
end