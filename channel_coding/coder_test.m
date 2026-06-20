
clear coder
coder = channelCoding(3/4, 7);

addr_tx = [1 0 1 0 1 0 1 0]
addr_rx = [0 0 1 1 1 1 1 1]
msg = "abcd"
preamble_L = 7
coded = coder.code(preamble_L,addr_tx,addr_rx, msg, "text")

[a,b,c] = coder.decode(preamble_L, coded,"text")