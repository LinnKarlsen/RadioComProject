classdef msgReceiver < handle
    
    properties
        storage;
        frame_count;
        frame_count_threshold;
        end_count;
        end_count_threshold;
        end_idx;
        end_flag;  % equal to 1 when END indicator bit is high
        prev_num;
        max_pck_num;

    end
    
    methods

        % Constructor for messageReceiver class
        function obj = msgReceiver(frame_count_threshold, end_count_threshold, max_pck_num)
            obj.max_pck_num = max_pck_num;
            obj.storage = strings(1, obj.max_pck_num);
            obj.frame_count = 0;
            obj.frame_count_threshold = frame_count_threshold;
            obj.end_count = 0;
            obj.end_count_threshold = end_count_threshold;
            obj.end_idx = 0;
            obj.end_flag = 0;
            obj.prev_num = 0;
        end

        % Set all properties to their initial values
        function reset_properties(obj)
            obj.storage = strings(1, obj.max_pck_num);
            obj.frame_count = 0;
            obj.end_count = 0;
            obj.end_idx = 0;
            obj.end_flag = 0;
            obj.prev_num = 0;
        end

        % Message Concatenator
        function concat_msg = concatenate_msg(obj)
            stored_msgs = obj.storage;

            % Remove first empty strings
            idx = find(stored_msgs ~= "", 1, 'first');  % first non-empty index
            if ~isempty(idx)
                stored_msgs = stored_msgs(idx:end);
            end

            % Remove final empty strings
            idx = find(stored_msgs ~= "", 1, 'last');  % last nonzero index
            if ~isempty(idx)
                stored_msgs = stored_msgs(1:idx);
            end

            % Replace empty strings with "~??~"
            mask = (stored_msgs == "");
            stored_msgs(mask) = "~??~";

            % end_idx, we return the entire string
            if (obj.end_idx ~= 0)&&(obj.end_idx <= length(stored_msgs))
                if sum(mask) < obj.max_pck_num + 1
                    concat_msg = strjoin(stored_msgs(1:obj.end_idx), '');
                else
                    concat_msg = "x";
                end
            else
                concat_msg = "."; %strjoin(stored_msgs, "");
            end
        end

        % Store each msg
        function store_msg(obj, msg, num, end_flag)
            
            % If the message includes an END signal, we store current number
            if (end_flag==1)
                obj.end_idx = num;
                obj.end_flag = 1;
            end

            % Store message in the correct location
            obj.storage(num) = msg;

        end

        % Call this function on each frame
        function [concat_msg, packet_error_flag, valid_cont] = store_msgs(obj, msgs, nums, end_flags)

            packet_error_flag = 0;

            if ~isempty(msgs)

                % Counter update
                obj.frame_count = 0;
                
                msgs = string(msgs);

                N_pckts = height(msgs);
    
                % Call store_msg method for each msg
                for k=1:N_pckts
                    if nums(k) < 256
                        obj.store_msg(msgs(k), nums(k)+1, end_flags(k));
                    end
                end

                packet_error_flag = 0;
                if obj.prev_num + 1 < nums(1)
                    packet_error_flag = 1;
                end
                obj.prev_num = nums(end);
            
            else
                obj.frame_count = obj.frame_count + 1;
                concat_msg = [];
            end

            % Counter for end update
            if(obj.end_flag == 1)
                obj.end_count = obj.end_count + 1;
            end

            % Decide if we return concatenated msg
            % If the end countdown has been finalized, we return concatenated message
            if obj.end_count_threshold < obj.end_count
                concat_msg = obj.concatenate_msg();
                obj.reset_properties();
                valid_cont = true;
            % If there is no current end countdown, and frame countdown has been finalized, we return concatenated msg
            elseif (obj.end_flag == 0)&&(obj.frame_count_threshold < obj.frame_count)
                concat_msg = obj.concatenate_msg();
                obj.reset_properties();
                valid_cont = false;
            else
                valid_cont = false;
                concat_msg = [];
            end
        end
    end
end