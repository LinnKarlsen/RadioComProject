msgs = msgReceiver(4, 1);

msgs.store_msg("hola", 1, 0)

msgs.store_msg(" com", 2, 0)

msgs.store_msg("o est", 3, 0)

msgs.store_msg("as V", 4, 0)

msgs.store_msg("asek", 5, 0)

msgs.store_msg("END ", 9, 1)

msgs.store_msg("!!! ", 6, 0)

msgs.store_msg("wow!", 7, 0)

concat_msg = msgs.store_msgs()

%%

msgs = msgReceiver(4, 1);

concat_msg = msgs.store_msgs(['hola'; ' com'; 'o es'; 'tas '], [1; 2; 3; 4], [0; 0; 1; 0])

concat_msg = msgs.store_msgs(["END "; "!!! "; "wow!"], [7; 6; 5], [0; 0; 0])

concat_msg = msgs.store_msgs(["END "; "!!! "; "wow!"], [8; 9; 10], [0; 0; 0])
