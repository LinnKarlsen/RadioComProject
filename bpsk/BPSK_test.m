clear all
close all

%% Parameters
number_of_tests = 1e3;
number_of_symbols = 1e3;
samplesPerSymbol = 1e3;

plotStartSymbol = 1;
plotEndSymbol = 5;

%% Channel
SNR = 20;
channel = comm.AWGNChannel('NoiseMethod','Signal to noise ratio (SNR)', 'SNR', SNR);

%% Vector as Filter
pulse_shape = ones(samplesPerSymbol, 1);
matched_filter = conj(pulse_shape(end:-1:1));
modem = BPSK(pulse_shape, matched_filter, samplesPerSymbol, samplesPerSymbol);

% Test
errors = 0;
for i = 1:number_of_tests
    bits = sign(randn(number_of_symbols, 1));
    signal_tx = modem.modulate(bits);
    signal_rx = channel(signal_tx);
    if bits ~= modem.demodulate(signal_rx)
        errors = errors + 1;
    end
end

disp(["Number of errors when using vectors: ", errors])
figure
title("with vectors")
hold on
stem((1:number_of_symbols)*samplesPerSymbol, bits)
plot(1:(number_of_symbols*samplesPerSymbol), signal_tx)
plot(1:(number_of_symbols*samplesPerSymbol), signal_rx)
stem((1:number_of_symbols)*samplesPerSymbol, modem.demodulate(signal_rx))
legend("bits", "signal_tx", "signal_rx", "demod")
axis([(plotStartSymbol*samplesPerSymbol) (plotEndSymbol*samplesPerSymbol) 1.1*min([bits; signal_tx; signal_rx]) 1.1*max([bits; signal_tx; signal_rx])])

%% comm.<Filter> as filter
pulse_shape = comm.RaisedCosineTransmitFilter( ...
    "FilterSpanInSymbols",number_of_symbols ...
    , "Gain", 1 ...
    , "OutputSamplesPerSymbol", samplesPerSymbol ...
    , "RolloffFactor", 0.1 ...
    , "Shape", "Square root" ...
    );
matched_filter = comm.RaisedCosineReceiveFilter( ...
    "DecimationFactor", samplesPerSymbol ...
    , "DecimationOffset", 0 ...
    , "FilterSpanInSymbols", number_of_symbols ...
    , "Gain", 1 ...
    , "InputSamplesPerSymbol", samplesPerSymbol ...
    , "RolloffFactor", 0.1 ...
    , "Shape", "Square root" ...
    );
modem = BPSK(pulse_shape, matched_filter, samplesPerSymbol, samplesPerSymbol);

% Test
errors = 0;
for i = 1:number_of_tests
    bits = sign(randn(number_of_symbols, 1));
    signal_tx = modem.modulate(bits);
    signal_rx = channel(signal_tx);
    if bits ~= modem.demodulate(signal_rx)
        errors = errors + 1;
    end
end

disp(["Number of errors when using comm.<filter>: ", errors])

figure
title("with comm.<filter>")
hold on
stem((1:number_of_symbols)*samplesPerSymbol, bits)
plot(1:(number_of_symbols*samplesPerSymbol), signal_tx)
plot(1:(number_of_symbols*samplesPerSymbol), signal_rx)
stem((1:number_of_symbols)*samplesPerSymbol, modem.demodulate(signal_rx))
legend("bits", "signal_tx", "signal_rx", "demod")
axis([(plotStartSymbol*samplesPerSymbol) (plotEndSymbol*samplesPerSymbol) 1.1*min([bits; signal_tx; signal_rx]) 1.1*max([bits; signal_tx; signal_rx])])