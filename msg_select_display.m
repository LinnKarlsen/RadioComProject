function msg_select_display(fileNames)
    disp("Available message files:")
    for k=1:numel(fileNames)
        disp("["+num2str(k)+"]  "+fileNames(k))
    end
end