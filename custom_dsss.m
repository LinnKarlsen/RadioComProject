classdef custom_dsss
    
    properties
        preamble_prn;
        payload_prn;
        chips_per_symbol;
        chip_sps;
        payload_length;
        payload_chip_length;
        payload_prn_ext;        
    end
    
    methods

        % Constructor for symbolSync class
        function obj = custom_dsss(preamble_prn, payload_prn, chips_per_symbol, chip_sps, payload_length)

            % Received values
            obj.preamble_prn        = preamble_prn;
            obj.payload_prn         = payload_prn;
            obj.chips_per_symbol    = chips_per_symbol;
            obj.chip_sps            = chip_sps;
            obj.payload_length      = payload_length;
            obj.payload_chip_length = obj.payload_length * obj.chips_per_symbol;

            % extended PRN sequence for entire payload
            tmp = repmat(obj.payload_prn, 1, ceil(obj.payload_chip_length / length(obj.payload_prn)));
            obj.payload_prn_ext = tmp(1:obj.payload_chip_length);

        end
        
        function packet_spread = spread(obj, payload)

            packet_spread = [obj.preamble_prn, repelem(payload, obj.chips_per_symbol).*obj.payload_prn_ext];

        end

        function payload = despread(obj, data)

            % Downsample to chip rate (if data is data_out instead of samples_out)
            % packet_spread = data(:,1:obj.chip_sps:obj.payload_chip_length*obj.chip_sps);

            % Despreading and downsampling to symbol rate
            payload = zeros(height(data), obj.payload_length);
            for h=1:height(data)
                packet_despread = data(h,:) .* obj.payload_prn_ext;
                for k=0:(obj.payload_length-1)
                    start_idx = k*obj.chips_per_symbol + 1;
                    payload(h,k+1) = sum(packet_despread(start_idx:start_idx+obj.chips_per_symbol-1));
                end

            end
        end


    end
end