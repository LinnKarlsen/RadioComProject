classdef symbolSync
    properties
        n_tolerated_zeros = 3;
        local_peaks_diff = 0.80;
        mtch_pwr_threshold = 0.3;
        threshold = 0.75;
        sps;
        chips_per_symbol;
        spc;
        sync_seq;
        fft_sync_seq;
        bits_in_pck;
        buffer_size;
        buffer_size_after_concat;
        fft_length;
        sync_seq_len;
        filt_delay;
        pck_len_smpl;
        drop_trshld;
        samples_per_packet;

        rot_freq
        rotated_preambles;
        fft_rotated_preambles;
    end
    
    methods

        % Constructor for symbolSync class
        function obj = symbolSync(threshold, samples_per_symbol, chips_per_symbol, spc, sync_seq, bits_in_packet, samples_per_packet, buffer_size, buffer_size_after_concat, filt_delay, drop_trshld, sampleRate)
            obj.threshold = threshold;
            obj.sps = int32(samples_per_symbol);
            obj.chips_per_symbol = chips_per_symbol;
            obj.spc = spc;
            obj.sync_seq = upsample(sync_seq, spc);
            obj.sync_seq_len = length(sync_seq);
            obj.bits_in_pck = bits_in_packet;
            obj.buffer_size = buffer_size;
            obj.buffer_size_after_concat = buffer_size_after_concat;
            obj.fft_length = buffer_size_after_concat + obj.sync_seq_len - 1;
            obj.filt_delay = filt_delay;
            obj.pck_len_smpl = samples_per_symbol * bits_in_packet;
            obj.drop_trshld = drop_trshld;
            obj.samples_per_packet = samples_per_packet;

            % Rotated Preambles
            obj.rot_freq = [-6400, -4800, -3200, -1600, 1600, 3200, 4800, 6400];
            obj.rotated_preambles = zeros(length(obj.rot_freq), length(obj.sync_seq));
            t = (1:length(obj.sync_seq))/(sampleRate);
            for k=1:length(obj.rot_freq)
                obj.rotated_preambles(k, :) = obj.sync_seq .* exp(1j * 2* pi * obj.rot_freq(k) * t);
            end

            % Preamble FFTs to reduce computational costs
            obj.fft_sync_seq = fft(obj.sync_seq(end:-1:1), obj.fft_length);

            obj.fft_rotated_preambles = zeros(length(obj.rot_freq), obj.fft_length);
            for k=1:length(obj.rot_freq)
                obj.fft_rotated_preambles(k, :) = fft(obj.rotated_preambles(k,end:-1:1), obj.fft_length);
            end
        end

        function match = correlate_against_preamble_normalized(obj, r_energy, s_energy, data_stream, s)

            % Raw correlation
            raw = filter(s(end:-1:1), 1, data_stream);
            
            % Avoid division by zero
            denom = sqrt(r_energy * s_energy) + eps;
            
            % Normalized correlation
            match = abs(raw) ./ denom;
        
        end

        function [match, best_idx] = correlate_against_rotated_preamble_normalized(obj, match_ref, r_energy, s_energy, data_stream, rotated_preambles)

            num_rot = size(obj.rotated_preambles, 1);
            best_score = abs(max(match_ref));
            best_idx = 0;
            match = [];
            last_useful_score = 1;

            for k = 1:num_rot
                
                curr_match = correlate_against_preamble_normalized(obj, r_energy, s_energy, data_stream, rotated_preambles(k,:));

                score = max(abs(curr_match));

                % We exit the loop right away if the correlation peak is considerably better
                if (score > obj.mtch_pwr_threshold + 0.1)
                    best_score = score;
                    best_idx = k;
                    match = curr_match;
                    break
                end

                % Exit the loop, if score is worse than the previous, and previous surpassed power threshold
                if (score < last_useful_score) && (last_useful_score ~= 1)
                    best_score = last_best_score;
                    best_idx = last_best_idx;
                    match = last_match;
                    break
                end

                % Else, we continue comparing to attempt to find the best one
                if (score > best_score) && (score>obj.mtch_pwr_threshold)
                    best_score = score;
                    best_idx = k;
                    match = curr_match;
                end

                % Store the last reasonable estimate
                if (score > obj.mtch_pwr_threshold)
                    last_useful_score = score;
                    last_best_score = score;
                    last_best_idx = k;
                    last_match = curr_match;
                end
                   
            end

            if best_idx == 0
                %disp("No preamble rotation yielded better peak detection.");
                match = match_ref;
            else
                %disp("Symbol Sync preamble rotated by "+num2str(obj.rot_freq(best_idx)))
            end
        
        end

        % Detecting start of the package
        function peak_cor = std_opt(obj, peaks, sig_in, range)
            peak_cor = peaks;
            std_val = 0;
            std_val_min = Inf;
            sig_in = abs(sig_in);
            for n = 1:length(peaks)
                if (obj.pck_len_smpl + peaks(n) + range) > length(sig_in)
                    packet_cut = sig_in((peaks(n) - range):(obj.pck_len_smpl + peaks(n)));
                    mltpl = 1;
                else
                    packet_cut = sig_in((peaks(n) - range):(obj.pck_len_smpl + peaks(n) + range));
                    mltpl = 2;
                end
                std_val_min = Inf;
                for k = 1:(mltpl*range + mltpl-1)
                    std_val = std(packet_cut(k:obj.spc:end));    % sps -> spc
                    if std_val < std_val_min
                        std_val_min = std_val;
                        peak_cor(n) = peaks(n)+(k-(range + mltpl-1));
                    end
                end
            end
        end
        

        function [sync_preamble, payload_chips_out, data_out, peak_idx, frg, fault_pckts, match_normalized] = sync(obj, data_stream, concat, fft_comp)
            peak_idx = [];
            payload_chips_out = [];
            frg = [];
            fault_pckts = [];
            sync_preamble = [];
            data_out = [];
            if concat == true
                data_stream_length = obj.buffer_size + obj.samples_per_packet - obj.filt_delay;
            else
                data_stream_length = obj.buffer_size - obj.filt_delay;
            end 
            
            %disp(data_stream_length)
            % If you change frame length, uncomment this line to fix errors
            %data_stream_length = obj.buffer_size;
            %disp(size(data_stream))
            data_stream_length = length(data_stream);

            % Precompute to reduce computational costs
            sync_seq = obj.sync_seq;
            s_energy = sum(abs(sync_seq).^2);                    % Preamble energy
            r_energy = filter(ones(length(sync_seq),1), 1, abs(data_stream).^2);    % Average Datastream energy across a sliding window

            % Correlate against the preamble sequence
            match_normalized = obj.correlate_against_preamble_normalized(r_energy, s_energy, data_stream, sync_seq);

            % If correlation is weak, we attempt to find a better peak by correalating against a rotated preamble
            % This block shuts down when measurements are being made because, when combined, they cause overflows
            if ~fft_comp
                if max(match_normalized)<obj.mtch_pwr_threshold + 0.1
                    %disp("Will attempt to correlate against rotated preamble...")
                    match_normalized = obj.correlate_against_rotated_preamble_normalized(match_normalized, r_energy, s_energy, data_stream, obj.rotated_preambles);
                end
            end

            match_normalized = match_normalized(1:data_stream_length);

            passed_pwr_thrsh = false;
            if max(match_normalized)>obj.mtch_pwr_threshold
                passed_pwr_thrsh = true;
                match = match_normalized / max(match_normalized);  % Normalize to interval [0,1]
            % else
            %     passed_pwr_thrsh = false;
            end
            %match = match_normalized;
            %passed_pwr_thrsh = true;
            if passed_pwr_thrsh

                % Find correlation peaks above a certain threshold
                [vals, peaks] = findpeaks(match, "MinPeakHeight", obj.threshold);% "MinPeakDistance", pck_len
                
                 % detection of fragmented packet at the end
                vals_end = vals;
                vals_end(peaks < (data_stream_length  - obj.pck_len_smpl)) = 0;
                if sum(vals_end ~= 0) > 0
                    [~, best_peak] = max(vals_end);
                    frg = peaks(best_peak) - obj.spc*obj.sync_seq_len + 1;
                else
                    frg = [];
                end
    
                %discard peaks too close to start and end
                mask = (peaks >= (obj.spc*obj.sync_seq_len)) & (peaks < (data_stream_length - obj.pck_len_smpl));
                peaks = peaks(mask); % ignore peaks too close to beginning or end
                %%%%%%%%%%%%%%%%%%% PEAK FILTERING %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
    
                if ~isempty(peaks)
                    if rms(data_stream(1:(obj.spc*obj.sync_seq_len)))^2 > 2.5 % try to find the max peak at the beggining if fragmented packet at start
                        vals_start = vals(mask);
                        vals_start(peaks > (obj.sps*obj.sync_seq_len + obj.pck_len_smpl)) = 0;
                        [~, best_peak] = max(vals_start);
                        peak = peaks(best_peak);
                        k = best_peak;
                    else
                        peak = peaks(1);
                        k = 1;
                    end
    
                    N_peaks = length(peaks);
                    peak_idx = zeros(1, N_peaks);
                    payload_chips_out = zeros(N_peaks, obj.bits_in_pck * obj.chips_per_symbol);
                    sync_preamble = zeros(N_peaks, obj.sync_seq_len);
                    data_out = zeros(N_peaks, obj.bits_in_pck * obj.sps);
                    fault_pckts = 0;
    
                    while k <= N_peaks
                        
                        %optimization of start of the packet
                        peak = std_opt(obj, peak, data_stream, 2);
                        %peak_idx = peak_idx+1;
    
                        sampled = data_stream(peak : obj.spc :(peak + obj.pck_len_smpl - 1)); % downsample raw packet to chips
                        match_cut = match(peak : (peak + obj.pck_len_smpl - 1)); % select the packet from the corelation signal
                        match_cut = match_cut(find(match_cut < obj.local_peaks_diff * match(peak), 1, 'first') : end); % izolate part of the corr signal from next peak lower than x% from first peak
                        local_over_trshld = sum(match_cut >= (obj.local_peaks_diff * match(peak))); % calculate num of peaks over x% from the first peak
                        % if there is too many high peaks or we have too
                        % many zeros in the ship sampled packet it is
                        % probbably noise and we ignore this packet
                        if (sum(abs(sampled) < obj.drop_trshld) < obj.n_tolerated_zeros) || local_over_trshld <= 0
                            peak_idx(k) = peak;
                            payload_chips_out(k,:) = transpose(sampled);
                            data_out(k,:) = data_stream(peak : (peak + obj.pck_len_smpl - 1));
                            sync_preamble(k,:) = data_stream((peak - obj.sync_seq_len*obj.spc + 1): obj.spc :peak);
                            k = find((peaks - peak - obj.pck_len_smpl) > 0, 1, 'first');
                        else
                            k = k + 1;
                            fault_pckts = fault_pckts + 1;
                        end
    
                        if k <= N_peaks
                            peak = peaks(k);
                        end
    
                    end
                    mask = peak_idx > 0;
                    peak_idx = peak_idx(mask);
                    payload_chips_out = payload_chips_out(mask, :);
                    data_out = data_out(mask, :);
                    sync_preamble = sync_preamble(mask, :);

                end

            end

            % Empty outputs if no peaks were found
            if isempty(peak_idx)
                payload_chips_out = [];
                frg = [];
                fault_pckts = [];
                sync_preamble = [];
                data_out = [];
                peak_idx = [];
            end

        end

        %% NOT IN USE

        function match = fft_correlate_against_preamble_normalized(obj, r_energy, s_energy, data_stream_fft, datastream_length, s_fft)

            % Correlation computed in the frequency domain
            tic
            corr = abs(ifft(data_stream_fft .* s_fft).');
            raw = corr(1:datastream_length);
            disp("iift of product")
            toc

            % Avoid division by zero
            denom = sqrt(r_energy * s_energy) + eps;
            
            % Normalized correlation
            match = abs(raw) ./ denom;
        
        end

        function [match, best_idx] = fft_correlate_against_rotated_preamble_normalized(obj, match_ref, r_energy, s_energy, fft_data_stream, data_stream_length, fft_rotated_preambles)

            num_rot = size(obj.rotated_preambles, 1);
            best_score = abs(max(match_ref));
            best_idx = 0;
            match = [];
            last_useful_score = 1;

            for k = 1:num_rot
                
                curr_match = fft_correlate_against_preamble_normalized(obj, r_energy, s_energy, fft_data_stream, data_stream_length, fft_rotated_preambles(k,:));

                score = max(abs(curr_match));

                % We exit the loop right away if the correlation peak is considerably better
                if (score > obj.mtch_pwr_threshold + 0.1)
                    best_score = score;
                    best_idx = k;
                    match = curr_match;
                    break
                end

                % Exit the loop, if score is worse than the previous, and previous surpassed power threshold
                if (score < last_useful_score) && (last_useful_score ~= 1)
                    best_score = last_best_score;
                    best_idx = last_best_idx;
                    match = last_match;
                    break
                end

                % Else, we continue comparing to attempt to find the best one
                if (score > best_score) && (score>obj.mtch_pwr_threshold)
                    best_score = score;
                    best_idx = k;
                    match = curr_match;
                end

                % Store the last reasonable estimate
                if (score > obj.mtch_pwr_threshold)
                    last_useful_score = score;
                    last_best_score = score;
                    last_best_idx = k;
                    last_match = curr_match;
                end
                   
            end

            if best_idx == 0
                disp("No preamble rotation yielded better peak detection.");
                match = match_ref;
            else
                disp("Symbol Sync preamble rotated by "+num2str(obj.rot_freq(best_idx)))
            end
        
        end
        

        function match = correlate_against_preamble(obj, data_stream)

            % Correlate against the preamble sequence
            match = filter(obj.sync_seq(end:-1:1), 1,data_stream );
            match = abs(match);
            match = match / (max(match)+eps);            

        end
    end
end