% EDFCompile.m
% -------------------------------------------------------------------------
% Step 1 of the analysis: compile EDF files into a single MATLAB file.
%
% Reads every new .edf file in the EDFs folder (using edfread.m) and stores
% the results in a cell array called "data", which is saved as data.mat.
%
% Layout of "data" (row 1 holds the column labels):
%   data{n,1}  file name
%   data{n,2}  EEG signal, channels x samples
%   data{n,3}  EDF header (struct)
%   data{n,4}  recording start date (dd.mm.yy)
%   data{n,5}  recording start time (hh.mm.ss)
%
% Expected folder layout:
%   <this folder>/EDFCompile.m
%   <this folder>/EDFs/edfread.m    <- edfread.m must sit with the .edf files
%   <this folder>/EDFs/*.edf
%
% Output: <this folder>/data.mat
% -------------------------------------------------------------------------

%% USER SETTINGS ----------------------------------------------------------
% By default the script looks for a folder called "EDFs" next to itself and
% saves data.mat next to itself. Change edfFolder / outputFolder only if
% your folders are set up differently.
scriptFolder = fileparts(mfilename('fullpath'));
if isempty(scriptFolder), scriptFolder = pwd; end
edfFolder    = fullfile(scriptFolder, 'EDFs');   % .edf files AND edfread.m
outputFolder = scriptFolder;                     % where data.mat is stored
dataFile     = fullfile(outputFolder, 'data.mat');
% -------------------------------------------------------------------------

%% Load an existing data.mat, or start a new one
if exist(dataFile, 'file') == 2
    S = load(dataFile);
    data = S.data;
else
    data = {'Filename' 'EEG Raw Data' 'EEG Header' 'EEG Start Date' 'EEG Start Time'};
    save(dataFile, 'data');
end

%% Read each new EDF file
cd(edfFolder)              % edfread.m must be in this folder
edfs = dir;
rdif = 1;                  % row offset; increases by 1 when edfread.m is passed,
                           % so rows in "data" stay consecutive (row 1 = labels)
for i = 3:size(edfs,1)     % start at 3 to skip the "." and ".." entries
    filename = edfs(i).name;
    if ~strcmp(filename, 'edfread.m')
        % Is this file already in data?
        new = true;
        for j = 2:size(data,1)
            if strcmp(data(j,1), filename)
                new = false;
            end
        end
        if new && strcmp(filename(end-3:end), '.edf')
            disp([filename ' is being processed.'])
            [hdr, record] = edfread(filename);
            data{i-rdif,1} = filename;
            data{i-rdif,2} = record;
            data{i-rdif,3} = hdr;
            data{i-rdif,4} = hdr.startdate;
            data{i-rdif,5} = hdr.starttime;
        else
            disp(' ')
            disp([filename ' is not a "NEW" EDF file or not an EDF file. It was skipped.'])
            disp(' ')
        end
    else
        rdif = rdif + 1;
    end
end

%% Save
save(dataFile, 'data', '-v7.3');    % -v7.3 allows files larger than 2 GB
cd(scriptFolder)
disp('All Done!');
