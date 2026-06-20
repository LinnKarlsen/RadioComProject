function contents = read_txt_files(folder, fileNames)
    
    % Ensure fileNames is a string array
    fileNames = string(fileNames);

    % Preallocate output
    contents = strings(size(fileNames));
    
    for i = 1:numel(fileNames)
        % Build full path automatically
        fullPath = fullfile(folder, fileNames(i));
        
        if isfile(fullPath)
            contents(i) = string(fileread(fullPath));
        else
            contents(i) = "";
            warning("File not found: " + fullPath);
        end
    end
end