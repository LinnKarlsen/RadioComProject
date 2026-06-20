%% ADALM-PLUTO Receiver - Real-Time PSD and IQ
close all
clear all

%% SDR and RX Settings

% SDR receiver settings
rx = sdrrx('Pluto', 'RadioID', 'usb:0');
rx.CenterFrequency = 868e6;      
rx.BasebandSampleRate = 1e6;      
rx.GainSource = 'Manual' ;
rx.Gain = 10; % Raised for better signal visibility
% rx.SamplesPerFrame = 1024*32; % Default value is 20000


% Signal Parameters
R = 20e3;  % Data rate
sps = floor(rx.BasebandSampleRate/R);
roll_off = 0.5;
rrc_span = 8;
rrc_filt = rcosdesign(roll_off, rrc_span, sps, "sqrt");

% Sync Configuration
threshold = 0.85;                 % Treshold for detecting preamble through cross-correlation
sync = symbolSync(threshold);
packet_length = 71;

% Decoding
coder = channelCoding(3/4, 7);

%% GUI Settings

%% GUI Settings

% Preparing the GUI
fgh = figure('Name','Pluto Receiver - PSD and IQ','NumberTitle','off', 'Color', 'w');
t = tiledlayout(fgh,3,2,'Padding','compact','TileSpacing','compact');

% (1) Power Spectral Density
nexttile(t,1);
axh_psd = gca;
lnh = plot(axh_psd, nan, nan);
title('Power spectrum (Real-time)');
xlabel('Frequency (Hz)'); ylabel('(dB/Hz)');
grid on; 
ylim([-120 0]); % Adjusted range for normalized signal
xlim([-50e3 50e3])

% (2) IQ Constellation Diagram
nexttile(t,2);
axh_iq = gca;
hold(axh_iq,'on');
h_scatter = scatter(axh_iq, nan, nan, 10, 'filled');
title('IQ Constellation');
xlabel('In-Phase'); ylabel('Quadrature');
axis(axh_iq, 'equal'); grid on;
xlim([-1.5 1.5]); ylim([-1.5 1.5]);

% (3) Received Signal, after RRC Matched Filtering
nexttile(t,3);
axh_smpls = gca;
hold(axh_smpls,'on');
h_smpls = plot(axh_smpls, NaN, NaN);
title('Received Signal after RRC Receive Filter');
xlabel('t');
ylabel('Val');
grid(axh_smpls,'on');
h_packet = stem(axh_smpls, NaN, NaN);
xdata_rxSignal = linspace(0, (rx.SamplesPerFrame-1)/rx.BasebandSampleRate, rx.SamplesPerFrame);

% (4) Correlation / peak detection plot
nexttile(t,4);
axh_sync = gca; 
hold(axh_sync,'on'); 
grid(axh_sync,'on');
% Normalized cross correlation
h_corr = plot(axh_sync, nan, nan, 'b-', 'LineWidth', 1.0, 'DisplayName', '|xcorr|');
% Markers for detected peaks
h_corr_peaks = stem(axh_sync, nan, nan, 'r', 'filled', 'DisplayName', 'Peaks');
h_corr_peaks.Marker = '^';
h_corr_peaks.MarkerSize = 6;
% Titles and labels
title(axh_sync, sprintf('Sync Correlation Peaks (Frame = %d)', rx.SamplesPerFrame));
xlabel(axh_sync, 'Lag (samples)'); 
ylabel(axh_sync, 'Normalized amplitude');
legend(axh_sync, 'Location', 'best');

% (5) Eye Diagram
nexttile(t,5);
axh_eye = gca; 
hold(axh_eye,'on'); 
grid(axh_eye,'on');
eyeSpanSym = 2;     
eyeLen    = eyeSpanSym * sps;
nEyeTraces = floor(packet_length/eyeSpanSym);
t_eye      = linspace(-eyeSpanSym/2, eyeSpanSym/2, eyeSpanSym*sps);
% Pre-create line objects for fast updates
h_eye = gobjects(nEyeTraces,1);
for k = 1:nEyeTraces
    h_eye(k) = plot(axh_eye, nan, nan, 'b-', 'LineWidth', 0.8);
end
% Titles and labels
title(axh_eye, sprintf('Eye Diagram |x|  — %d traces, %d sps', nEyeTraces, sps));
xlabel(axh_eye, 'Time (symbols)'); 
ylabel(axh_eye, 'Amplitude');
xlim(axh_eye, [t_eye(1) t_eye(end)]);
ylim(axh_eye, [0 10]);            % for abs(.); use [-1.5 1.5] if plotting real(.)

%% RX and Signal Processing

rx_packet = [];

% Main Loop
while ishandle(fgh)

    % Receive signal
    buffer = rx();

    if isempty(buffer)
        continue;
    end

    rxSignal = double(buffer);

    if max(abs(rxSignal)) > 0


        % Filtering
        rxSignal_filt = filter(rrc_filt, 1, rxSignal);
        gd = (rrc_span * sps) / 2;
        rxSignal_filt = rxSignal_filt(gd+1:end);

    end

    % Power Spectral Density
    [pxx, f] = pwelch(rxSignal, 1024, 512, 1024, rx.BasebandSampleRate, 'centered');
    set(lnh, 'XData', f, 'YData', 10*log10(pxx + eps));

    drawnow limitrate;
end