classdef channelCoding
%Channel coding class which contains methods for creating packet ready for
%sendig and also for unpacking receuved data

    properties
        puncpat;
        trellis;
        FEC_rate;
        FEC_depth;
    end

    methods
        function obj = channelCoding(FEC_rate, FEC_depth)
            % Constructor for the channelCoding class prepares covolutional
            % coder and decoder
            % Input arguments:
            %   - FEC_rate(double) - coding rate from this list: 3/4, 5/6,
            %   7/8
            %   - FEC_depth(double) - constraingth length of the conv
            %   coding from list: 3, 5, 7

            obj.FEC_rate = FEC_rate;
            obj.FEC_depth = FEC_depth;

            if FEC_rate == 7/8 %setting punctuation matrix according to code rate
                obj.puncpat = [1, 1, 0, 1, 0, 1, 0, 1, 1, 0, 0, 1, 1, 0];
            elseif FEC_rate == 5/6
                obj.puncpat = [1, 1, 0, 1, 1, 0, 0, 1, 1, 0];
            else %3/4
                obj.puncpat = [1, 1, 0, 1, 1, 0];
            end

            if FEC_depth == 3 %setting ConstraintLength of the trellis
                obj.trellis = poly2trellis(3, [7 5]);
            elseif FEC_depth == 5
                obj.trellis = poly2trellis(5, [31 33]);
            else
                obj.trellis = poly2trellis(7, [171 133]);
            end
            
            if mod(32/obj.FEC_rate, numel(obj.puncpat)) ~= 0
                %warning("Incopatible input data length and punctuating matrix. Setting default value for code rate 3/4." )
                obj.FEC_rate = 3/4;
                obj.puncpat = [1, 1, 0, 1, 1, 0];
            end
        end
        
        function blob = data_blob(obj, addr_tx, addr_rx, flag, msg_no, data)
            % Creates one binary vector of data and adresses
            % Input parameters:
            %   - addr_tx(binary vector) - TX adders 3 bits
            %   - addr_rx(binary vector) - RX adders 4 bits
            %   - flag(bin) - 1bit 0 default, 1 end of the
            %   message
            %   - data(binary vector) - binary data to be sent, max length
            %   is 32b
            blob = [addr_tx addr_rx flag msg_no data];
        end

        function encoded = FEC_encode(obj, data_in)
            % Applies convolutional coding
            % Input parameters:
            %   -data_in(binary vector) - data to be conencoded
            encoded = convenc(data_in, obj.trellis, obj.puncpat);
        end
        
        function decoded = FEC_decode(obj, data_in)
            % Decodes conv. coded data
            % Input parameters:
            %   -data_in(binary vector) - data to be decoded
            decoded = vitdec(data_in, obj.trellis, 32, 'trunc', 'hard', obj.puncpat);
        end 

        function packet = create_packet(obj, L_preamble, data)
            % Create the packet by concatenating preamble and encoded data
            % Input parameters:
            %   -L_preable - length of preamble used for sync from list:
            %   4, 7, 11
            if L_preamble == 0
                preamble = [];
            elseif L_preamble == 4
                preamble = [+1 +1 0 +1];
            elseif L_preamble == 11
                preamble = [+1 +1 +1 0 0 0 +1 0 0 +1 0];
            else
                preamble = [0 0 0 1 1 0 1];
            end

            packet = [preamble, data];
        end 

        function [addr_tx, addr_rx, flag, msg_no, data] = open_packet(obj, packet)
            % Remove preamble and separate addresses and data from the packet
            data = packet(17:end);
            addr_tx = packet(1:3);
            addr_rx = packet(4:7);
            flag = packet(8);
            msg_no = packet(9:16);
        end

        function tx_bits = code(obj, preamble_L, addr_tx, addr_rx, flag, msg_no, msg, data_type, FEC)
            % Prepares packet to be sent and creates binary vector for
            % transmition
            % Input parameters:
            %   - L_preable - length of preamble used for sync from list:
            %   4, 7, 11
            %   - addr_tx(binary vector) - TX adders 8 bits
            %   - addr_rx(binary vector) - RX adders 8 bits
            %   - msg(binary vector) - data to be encoded
            %   - data_type(char string) - specifying if the msg is text or
            %   data
            % Output:
            %   - tx_data(binary vector) - binary vector of length 64 +
            %   L_preamble

            switch data_type
                case "text"
                    bin_msg = dec2bin(double(char(msg)), 8) - '0'; %create array of binary data, each row one character, paddin to 8bit
                    bin_msg = reshape(bin_msg,[1 numel(bin_msg)]);
                case "data"
                    msg = typecast(single(msg), 'uint32'); % Typecast to a 32-bit unsigned integer
                    bin_msg = reshape(dec2bin(msg, 32),[1 numel(bit_msg)]) - '0';
            end
            
            if length(bin_msg) < 32
                bin_msg = [bin_msg zeros(1, 32 - length(bin_msg))]; % Pad with zeros to make it 32 bits
            elseif length(bin_msg) > 32
                warning("Data length is %i which is bigger than 32, truncating to 32", length(bin_msg))
                bin_msg = bin_msg(1:32);
            end
            
            data_blob = obj.data_blob(addr_tx, addr_rx, flag, msg_no,bin_msg);
            if FEC
                encoded = obj.FEC_encode(data_blob);
            else
                encoded = [data_blob, repmat( [0 1], 1, 16/2)];
            end
            tx_bits = obj.create_packet(preamble_L, encoded);
        end

        function [addr_tx, addr_rx, flag, msg_no, data_out] = decode(obj, preamble_L, msg, data_type, FEC)
            % Decodes the received bit vector and returns addresses and
            % data
            msg = msg((preamble_L+1):end);
            if FEC
                decoded_blob = obj.FEC_decode(msg);
            else
                decoded_blob = msg(1:(end - 16));
            end
            
            [addr_tx, addr_rx, flag, msg_no, data] = obj.open_packet(decoded_blob);
            
              
            switch data_type
                case "text"
                    data = reshape(data, 4, []);
                    data_out = char(bin2dec(num2str(data(:, 2:end))));
                case "data"
                    data_out = typecast(uint32(bin2dec(num2str(data))), 'single');
            end

        end
    end
end
