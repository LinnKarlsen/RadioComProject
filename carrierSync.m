classdef carrierSync
    
    properties
        symRate;
        chips_per_symbol;
        preamble;
        chipRate;
        freq_estimate;
    end
    
    methods

        % Constructor for symbolSync class
        function obj = carrierSync(symRate, chips_per_symbol, preamble)
            obj.symRate = symRate;
            obj.chips_per_symbol = chips_per_symbol;
            obj.chipRate = symRate *chips_per_symbol;
            obj.preamble = preamble;
            obj.freq_estimate = 0;
        end

        % Data-aided coarse frequency compensation
        function [syncdPayload, syncdPreamble, estimate] = dataAidedSync_coarse(obj, payload_chips, preamble_chips)

            % Number of packets
            N_pckts = height(payload_chips);

            % Pre-rotate, to match phase-offsets
            for k=1:N_pckts
                phaseCorrSeq = preamble_chips(k,:) .* obj.preamble;
                phase = angle(phaseCorrSeq);
                phase_offset = phase(1);
                payload_chips(k,:) = payload_chips(k,:) .* exp(-1j * phase_offset);
                preamble_chips(k,:) = preamble_chips(k,:) .* exp(-1j * phase_offset);
            end

            % Add preambles of detected packets to average out noise
            preamble_chips_sum = zeros(1, length(preamble_chips));
            for k=1:N_pckts
                preamble_chips_sum = preamble_chips_sum + preamble_chips(k,:);
            end

            % Carrier Frequency estimate
            phaseCorrSeq = preamble_chips_sum .* obj.preamble;
            phaseCorrSeq = movmean(phaseCorrSeq, 5, 'Endpoints', 'discard');
            phase = unwrap(angle(phaseCorrSeq));
            phase = phase(2:end);
            t = (0:length(phase)-1);
            p = polyfit(t, phase, 1);
            f_est = p(1);                          % in [rad/sample]
            estimate = f_est*obj.chipRate/(2*pi);  % in [Hz]

            %Frequency correction
            time_payload = (0:length(payload_chips)-1);
            time_preamble = (-length(preamble_chips):-1);
            for k=1:N_pckts
                payload_chips(k,:) = payload_chips(k,:) .* exp(-1j*f_est*time_payload);
                preamble_chips(k,:) = preamble_chips(k,:) .* exp(-1j*f_est*time_preamble);
            end

            syncdPayload = payload_chips;
            syncdPreamble = preamble_chips;
        end
        
        % Data-aided phase offset compensation
        function [syncdPayload, syncdPreamble] = dataAidedSync_phase(obj, payload_chips, preamble_chips)

            % Number of packets
            N_pckts = height(payload_chips);
            
            for k=1:N_pckts

                % Phase offset estimation
                phaseCorrSeq = preamble_chips(k,:) .* obj.preamble;
                phaseCorrSeq = movmean(phaseCorrSeq, 5, 'Endpoints', 'discard');
                phase = unwrap(angle(phaseCorrSeq));
                phi0 = mean(phase(end-9:end));
                % We use the last 10 chips for phase estimation

                % Phase offset compensation
                payload_chips(k,:) = exp(-1j*phi0) * payload_chips(k,:);
                preamble_chips(k,:) = exp(-1j*phi0) * preamble_chips(k,:);

            end

            % Assign outputs
            syncdPayload = payload_chips;
            syncdPreamble = preamble_chips;
        end

        % Decide if frequency compensation is necessary
        function necessary = comp_necessary(obj, payload_sym, threshold)
            re_power = sum(abs(real(payload_sym)));
            im_power = sum(abs(imag(payload_sym)));
            power_ratio = im_power / (re_power + im_power);
            if power_ratio > threshold
                necessary = true;
            else
                necessary = false;
            end
        end

        % Fine Frequency compensation using the entire payload
        function [syncdPayload, estimate] = dataAidedSync_fine(obj, payload_sym)
        
            % Number of packets
            N_pckts = height(payload_sym);

            % Movemean value
            N = 5;
        
            % Calculate phase, and average them out
            phase_ext = zeros(1, length(payload_sym));
            for k=1:N_pckts
                phaseCorrSeq = payload_sym(k,:) .* sign(real(payload_sym(k,:)));
                phaseCorrSeq = movmean(phaseCorrSeq, N);
                phase = 0.5*unwrap(2*angle(phaseCorrSeq));
                phase_ext = phase_ext + phase;
            end
            phase_ext = phase_ext(N:end-N);
            phase_avg = (1/N_pckts)*phase_ext;

            % Frequency estimate
            t = (0:length(phase_avg)-1);
            p = polyfit(t, phase_avg, 1);
            f_est = p(1);                        % in [rad/sample]
            estimate = f_est*obj.symRate/(2*pi); % in [Hz]

            %Frequency correction
            time = (0:length(payload_sym)-1);
            for k=1:N_pckts
                payload_sym(k,:) = payload_sym(k,:) .* exp(-1j*f_est*time);
            end 

            % Assign output as rotated payload_chips
            syncdPayload = payload_sym;

        end


    end
end