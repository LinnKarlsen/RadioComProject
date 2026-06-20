function snr_db = measure_snr(sig_in, peak_idx, frg, preamble_len_smpl, payload_len_smpl)
%UNTITLED Summary of this function goes here
%   Detailed explanation goes here
sig_in = abs(sig_in);
signal_power = zeros(1, length(peak_idx) + 1);
signal_mask = ones(length(sig_in), 1);
signal_mask(frg:end) = 0;

noise_power = 0;
for p = 1:length(peak_idx)
    signal_power(p + 1) = rms(sig_in((peak_idx(p) - preamble_len_smpl -2):(peak_idx(p) +payload_len_smpl)))^2;
    signal_mask((peak_idx(p) - preamble_len_smpl -2): (peak_idx(p) + payload_len_smpl)) = 0;
end


if peak_idx(1) > (preamble_len_smpl + payload_len_smpl)
    beg = movmean(sig_in(1:(preamble_len_smpl + payload_len_smpl)), 32);
    mask_start = beg > sqrt(mean(signal_power))*0.7;
    [min_val, start_idx] = min(diff(mask_start));
    if min_val ~= 0
        signal_mask(1:(start_idx + 1)) = 0;
        signal_power(1) = rms(sig_in(1:(start_idx + 1)))^2;
    end
end

noise_power = mean((sig_in .* signal_mask).^2);
snr_db = 10*log10((signal_power(signal_power > 0)-noise_power)/ noise_power);
end