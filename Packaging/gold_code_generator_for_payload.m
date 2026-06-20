maxRun = 5; % allow at most 5 in a row
valid_codes = {};

for shift = 0:30
    m2_shifted = circshift(m2, shift);
    gold = xor(m1, m2_shifted);

    % Check run-length
    run = 1;
    ok = true;
    for i = 2:length(gold)
        if gold(i) == gold(i-1)
            run = run + 1;
            if run > maxRun
                ok = false;
                break;
            end
        else
            run = 1;
        end
    end

    if ok
        valid_codes{end+1} = gold;
    end
end