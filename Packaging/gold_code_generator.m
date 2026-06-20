% Parameters
N = 64;  % desired length

% Initial states (must be non-zero)
reg1 = [1 1 1 1 1];
reg2 = [1 0 0 1 1];

m1 = zeros(1,N);
m2 = zeros(1,N);

% Generate m-sequence 1: x^5 + x^2 + 1
for i = 1:N
    m1(i) = reg1(end);
    fb1 = xor(reg1(5), reg1(2));
    reg1 = [fb1 reg1(1:4)];
end

% Generate m-sequence 2: x^5 + x^4 + x^2 + x + 1
for i = 1:N
    m2(i) = reg2(end);
    fb2 = xor(xor(reg2(5), reg2(4)), xor(reg2(2), reg2(1)));
    reg2 = [fb2 reg2(1:4)];
end

% Shift m2 (choose shift value)
shift = 7;
m2_shifted = circshift(m2, shift);

% Gold code (binary)
gold = xor(m1, m2_shifted);

% Convert to bipolar
gold_bipolar = 2*gold - 1;

disp(gold')