classdef rxGUI
    
    properties

        % Radio Settings
        sps;
        BasebandSampleRate;
        SamplesPerFrame;
        samples_per_packet;

        % GUI elements
        fgh;
        t;
        axh_psd;
        lnh;
        axh_iq;
        h_scatter;
        axh_smpls;
        h_smpls;
        h_packet;
        xdata_rxSignal;
        xdata_rxSignal_concat;
        axh_sync;
        h_corr;
        h_corr_peaks;
        axh_eye;
        t_eye;
        h_eye;

        % Eye diagram
        nEyeTraces;
        eyeSpanSym;
        eyeLen;
    end
    
    methods

        % Construction and GUI initialization

        function obj = rxGUI(SamplesPerFrame, BasebandSampleRate, sps, payload_length, samples_per_packet)

            % Radio Settings
            obj.SamplesPerFrame = SamplesPerFrame;
            obj.BasebandSampleRate = BasebandSampleRate;
            obj.sps = sps;
            obj.samples_per_packet = samples_per_packet;
        
            % Preparing the GUI
            obj.fgh = figure('Name','Pluto Receiver - PSD and IQ','NumberTitle','off', 'Color', 'w');
            obj.t = tiledlayout(obj.fgh,3,2,'Padding','compact','TileSpacing','compact');
            
            % (1) Power Spectral Density
            nexttile(obj.t,1);
            obj.axh_psd = gca;
            obj.lnh = plot(obj.axh_psd, nan, nan);
            title('Power spectrum (Real-time)');
            xlabel('Frequency (Hz)'); ylabel('(dB/Hz)');
            grid on; 
            ylim([-120 0]); % Adjusted range for normalized signal
            xlim([-50e3 50e3])
            
            % (2) IQ Constellation Diagram
            nexttile(obj.t,2);
            obj.axh_iq = gca;
            hold(obj.axh_iq,'on');
            obj.h_scatter = scatter(obj.axh_iq, nan, nan, 10, 'filled');
            title('IQ Constellation');
            xlabel('In-Phase'); ylabel('Quadrature');
            axis(obj.axh_iq, 'equal'); grid on;
            xlim([-1.5 1.5]); ylim([-1.5 1.5]);
            
            % (3) Received Signal, after RRC Matched Filtering
            nexttile(obj.t,3);
            obj.axh_smpls = gca;
            hold(obj.axh_smpls,'on');
            obj.h_smpls = plot(obj.axh_smpls, NaN, NaN);
            title('Received Signal after RRC Receive Filter');
            xlabel('t');
            ylabel('Val');
            grid(obj.axh_smpls,'on');
            obj.h_packet = stem(obj.axh_smpls, NaN, NaN);
            obj.xdata_rxSignal = linspace(0, (obj.SamplesPerFrame-1)/obj.BasebandSampleRate, obj.SamplesPerFrame);
            obj.xdata_rxSignal_concat = linspace(0, (obj.SamplesPerFrame + obj.samples_per_packet-1)/obj.BasebandSampleRate, obj.SamplesPerFrame + obj.samples_per_packet);
            % (4) Correlation / peak detection plot
            nexttile(obj.t,4);
            obj.axh_sync = gca; 
            hold(obj.axh_sync,'on'); 
            grid(obj.axh_sync,'on');
            % Normalized cross correlation
            obj.h_corr = plot(obj.axh_sync, nan, nan, 'b-', 'LineWidth', 1.0, 'DisplayName', '|xcorr|');
            % Markers for detected peaks
            obj.h_corr_peaks = stem(obj.axh_sync, nan, nan, 'r', 'filled', 'DisplayName', 'Peaks');
            obj.h_corr_peaks.Marker = '^';
            obj.h_corr_peaks.MarkerSize = 6;
            % Titles and labels
            title(obj.axh_sync, sprintf('Sync Correlation Peaks (Frame = %d)', obj.SamplesPerFrame));
            xlabel(obj.axh_sync, 'Lag (samples)'); 
            xlim(obj.axh_sync, [0, obj.SamplesPerFrame + samples_per_packet]);
            ylim(obj.axh_sync, [0, 1]);
            ylabel(obj.axh_sync, 'Normalized amplitude');
            legend(obj.axh_sync, 'Location', 'best');
            
            % (5) Eye Diagram
            nexttile(obj.t,5);
            obj.axh_eye = gca; 
            hold(obj.axh_eye,'on'); 
            grid(obj.axh_eye,'on');
            obj.eyeSpanSym = 2;     
            obj.eyeLen    = obj.eyeSpanSym * obj.sps;
            obj.nEyeTraces = floor(payload_length/obj.eyeSpanSym);
            obj.t_eye      = linspace(-obj.eyeSpanSym/2, obj.eyeSpanSym/2, obj.eyeLen);
            % Pre-create line objects for fast updates
            obj.h_eye = gobjects(obj.nEyeTraces,1);
            for k = 1:obj.nEyeTraces
                obj.h_eye(k) = plot(obj.axh_eye, nan, nan, 'b-', 'LineWidth', 0.8);
            end
            % Titles and labels
            title(obj.axh_eye, sprintf('Eye Diagram |x|  — %d traces, %d sps', obj.nEyeTraces, obj.sps));
            xlabel(obj.axh_eye, 'Time (symbols)'); 
            ylabel(obj.axh_eye, 'Amplitude');
            xlim(obj.axh_eye, [obj.t_eye(1) obj.t_eye(end)]);
            ylim(obj.axh_eye, [-1 1]);            % for abs(.); use [-1.5 1.5] if plotting real(.)
        
        end

        % (1) Power Spectral Density
        function update_power_spectral_density_plot(obj, rxSignal)
            [pxx, f] = pwelch(rxSignal, 1024, 512, 1024, obj.BasebandSampleRate, 'centered');
            set(obj.lnh, 'XData', f, 'YData', 10*log10(pxx + eps));
        end

        % (2) IQ Constellation Diagram
        function update_constellation(obj, payload_sym)
            if ~isempty(payload_sym)
                iq_plot = payload_sym(1, :) / (max(abs(payload_sym(1, :))) + eps);
                set(obj.h_scatter, 'XData', real(iq_plot), 'YData', imag(iq_plot));
            end
        end

        % (3) Received Signal, after RRC Matched Filtering
        function update_received_signal_plot(obj, rxSignal)
            sig_len = length(rxSignal);
            if sig_len > obj.SamplesPerFrame
                set(obj.h_smpls, 'XData', obj.xdata_rxSignal_concat(1:sig_len), 'YData', abs(rxSignal));
            else
                set(obj.h_smpls, 'XData', obj.xdata_rxSignal(1:sig_len), 'YData', abs(rxSignal));
            end
        end

        % (4) Correlation / peak detection plot
        function update_peak_detection_plot(obj, match, peak_idx)
            set(obj.h_corr, 'XData', 1:length(match), 'YData', match);
            if ~isempty(peak_idx)
                set(obj.h_corr_peaks, 'XData', peak_idx, 'YData', match(peak_idx));
            else
                set(obj.h_corr_peaks, 'XData', nan, 'YData', nan);
            end
        end

        % (5) Eye Diagram
        function update_eye_diagram(obj, payload)
            if ~isempty(payload)
                data_out_abs = abs(payload(1,:));
                data_out_real = real(payload(1,:));
                scaling = max(data_out_abs);
                for k = 0:(obj.nEyeTraces-1)
                    eye_start = k*obj.sps*obj.eyeSpanSym + 1;
                    eye_end   = eye_start + obj.eyeLen - 1;
                    seg = data_out_real(eye_start:eye_end)/scaling;
                    set(obj.h_eye(k+1), 'XData', obj.t_eye, 'YData', seg);
                end
            end
        end


    end
end