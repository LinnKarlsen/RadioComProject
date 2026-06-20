classdef measurements < handle

    properties
        first_frame;
        noise_per_sample;
        noise_per_sample_list;
        noise_iter;
        noise_iter_total;
        pckts;
        pck_counter;
        payload_header_len;
        n_pckts;
        global_pck_counter;

    end

    methods

        % Constructor for symbolSync class
        function obj = measurements(noise_iter_total, n_pckts, payload_header_len)
            obj.first_frame = true;
            obj.noise_per_sample = 0;
            obj.noise_per_sample_list = [];
            obj.noise_iter = 0;
            obj.noise_iter_total = noise_iter_total;
            obj.pckts = zeros(n_pckts, payload_header_len);
            obj.pck_counter = 1;
            obj.payload_header_len = payload_header_len;
            obj.n_pckts = n_pckts;
            obj.global_pck_counter = 0;
        end

        function noise_ready = noise(obj, rxSignal)

            if obj.first_frame
                disp("Calculating noise floor, do not transmit yet...");
                obj.first_frame = false;
            end

            % Noise measurement in the current buffer
            obj.noise_per_sample_list = [obj.noise_per_sample_list, mean(abs(rxSignal).^2)];
            obj.noise_iter = obj.noise_iter + 1;

            % Average out if total iterations was achieved
            if obj.noise_iter == obj.noise_iter_total
                obj.noise_per_sample = mean(obj.noise_per_sample_list);
                noise_ready = true;
                disp("Noise measurement ready. Value: " + num2str(obj.noise_per_sample));
            else
                noise_ready = false;
            end

        end

        function snr_db = measure_snr(obj, sig_in, peak_idx, frg, preamble_len_smpl, payload_len_smpl, measure_noise_pwr)
            %UNTITLED Summary of this function goes here
            %   Detailed explanation goes here
            sig_in = (sig_in);
            signal_power = zeros(1, length(peak_idx) + 1);
            signal_mask = ones(length(sig_in), 1);
            signal_mask( 1:(preamble_len_smpl+payload_len_smpl) ) = 0; % start unusable due to potential package that is not detected
            signal_mask( (end-preamble_len_smpl-payload_len_smpl):end ) = 0; % end unusable due to potential package that is not detected

            noise_power = 0;
            for p = 1:length(peak_idx)
                signal_power(p + 1) = rms( sig_in((peak_idx(p)-preamble_len_smpl-2) : (peak_idx(p) +payload_len_smpl)) )^2;
                signal_mask( (peak_idx(p)-preamble_len_smpl-2) : (peak_idx(p)+payload_len_smpl) ) = 0;
            end

            % detection of peaks of packages in the start of the signal
            % if peak_idx(1) > (preamble_len_smpl + payload_len_smpl)
            %     beg = movmean(sig_in(1:(preamble_len_smpl + payload_len_smpl)), 32);
            %     mask_start = beg > sqrt(mean(signal_power))*0.7;
            %     [min_val, start_idx] = min(diff(mask_start));
            %     if min_val ~= 0
            %         signal_mask(1:(start_idx + 1)) = 0;
            %         signal_power(1) = rms(sig_in(1:(start_idx + 1)))^2;
            %     end
            % end
            if measure_noise_pwr
                noise_power = rms(sig_in .* signal_mask).^2;
            else
                noise_power = obj.noise_per_sample;
            end
            signal_power = signal_power(signal_power > 0)-noise_power;
            snr_db = 10*log10((signal_power(signal_power > 0))/ noise_power);
        end

        function [BER, PER] = measure_error(obj, reference, rx_data)
            ref_ext = repmat(reference, [height(rx_data) 1]);
            BER = (sum(ref_ext ~= rx_data, "all") / numel(rx_data)) * 100;
            PER = ((height(rx_data) - sum(all(ref_ext == rx_data, 2))) / height(rx_data)) * 100;
        end

        function EVM = measure_evm(obj, reference, symbols)
            EVM = 10*log10( (rms(symbols - reference)^2) / (rms(reference)^2) );
        end

        function pckts = catch_pckts(obj, packet)
            % Process the incoming packet for further analysis
            if ~isempty(packet)
                obj.pckts(obj.pck_counter, :) = packet; % Append new packet to the list
                pckts = [];
                if obj.pck_counter < obj.n_pckts
                    obj.pck_counter = obj.pck_counter + 1;
                    obj.global_pck_counter = obj.global_pck_counter + 1;
                else 
                    obj.pck_counter = 1;
                    obj.global_pck_counter = obj.global_pck_counter + 1;
                    pckts = obj.pckts;
                    obj.pckts = [];
                    %warning("capture matrix full")
                end

            end
        end
        function package_count = get_global_pck_counter(obj)
            package_count = obj.global_pck_counter;
        end
    end
end