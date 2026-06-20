%test = load("rxSignal_filt.mat");
datastream = rxSignal_filt;

figure; plot(1:length(datastream), datastream)

pnSequence = comm.PNSequence('Polynomial',[6 1 0],'SamplesPerFrame', 63);
preamble_prn = pskmod(pnSequence()',2);

sync_seq = upsample(preamble_prn, 4);

sampleRate = 800000;
chipRate = sampleRate/4;
rot_freq = [-6400, -4800, -3200, -1600, 0, 1600, 3200, 4800, 6400];
rotated_preambles = complex(zeros(length(rot_freq), length(sync_seq)));
t = (1:length(sync_seq))/(sampleRate);
for k=1:length(rot_freq)
    rotated_preambles(k, :) = sync_seq .* exp(1j * 2* pi * rot_freq(k) * t);
end

for k = 1:length(rot_freq)
    s = rotated_preambles(k, :);
    L = length(s);
            
    % Precompute preamble energy
    s_energy = sum(abs(s).^2);
    
    % Raw correlation
    raw = filter(s(end:-1:1), 1, datastream);
    
    % Compute sliding window energy of received signal
    r_energy = filter(ones(L,1), 1, abs(datastream).^2);
    
    % Avoid division by zero
    denom = sqrt(r_energy * s_energy) + eps;
    
    % Normalized correlation
    match = abs(raw) ./ denom;

    figure; plot(1:length(match), match); hold on; title("Freq: "+num2str(rot_freq(k))); hold off;
    ylim([0,1])
end
