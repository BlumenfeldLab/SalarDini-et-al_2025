% quantAnalysis_noFigsWithoutBilaterals.m
% -------------------------------------------------------------------------
% Step 2 of the analysis: EEG band power around each seizure.
%
% For every seizure (one EDF file each, taken from data.mat made by
% EDFCompile.m) this script
%   1. reads seizure times, onset side and electrode groups from Excel,
%   2. removes artifact segments listed in Excel (optional),
%   3. computes EEG band power in 1-second bins (FFT),
%   4. expresses power relative to a pre-seizure baseline,
%   5. sorts the result into brain regions and averages it across electrodes
%      and across seizures (type = 'Sz') or patients (type = 'Pt'),
%   6. builds the arrays that the later scripts use for time-course and bar
%      figures.
%
% Inputs (all read from the MATLAB current folder):
%   data.mat                                          from Step 1
%   Test.xlsx, TestSpared.xlsx, TestImpai.xlsx         sheets 1, 2 and 4 are read
%   TestSzOnset.xlsx                                  onset region per seizure
%   dataPower*.mat                                    only when complete = true
% Outputs (saved in the current folder):
%   dataPower.mat, dataPowerSpa.mat, dataPowerImp.mat
%   barGraphData.mat
%   plus many variables left in the workspace for the later scripts
%
% HOW TO READ THE TAGS IN THIS FILE
%   [DATASET-SPECIFIC DS-n]  depends on the original dataset. Check it, and
%                            change it to match your own data before running.
%   [ANALYSIS-SETTING AS-n]  a choice made for the original analysis. Keep it,
%                            or change it on purpose.
% The numbers DS-n / AS-n match the tables in README_Step2.md.
% Only comments were added, changed or removed (old commented-out code); the code itself is unchanged.
% -------------------------------------------------------------------------
warning('off','all')
% [ANALYSIS-SETTING AS-1] Run switches. A calling script can set skip = true to reuse the
% settings already in the workspace; otherwise the block below sets them.
if exist('skip','var') && skip == true
   clc
   warning
else
    % [ANALYSIS-SETTING AS-1]
    % complete = true : skip the slow power calculation and load the dataPower*.mat file saved by
    %                   an earlier run.
    % complete = false: recompute everything from data.mat. Set it to false the FIRST time (no
    %                   dataPower*.mat exists yet) and whenever the EDFs, the Excel sheets or the
    %                   analysis settings change.
    % removeArtft = true: exclude the artifact segments listed on sheet 2 of the workbook.
    % vali is not used in this script (it is kept for the later scripts).
    complete = true; 
    removeArtft = true; vali = false;
    close all
    %% Select 1 row from the following section:
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
     errBars = true; focus = false; %res = 10s bins on plots with error bars
 %   errBars = false; focus = true; %res = 1s bins on plots with error bars
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
  % [DATASET-SPECIFIC DS-4] which = 1 / 2 / 3 selects all / spared / impaired seizures. These groups
  % come from the original study. If your groups differ, see DS-1 and DS-4 in the README.
  which = 1; %1-All Seizures
%  which = 2; %2-Spared Seizures
%  which = 3; %3-Impaired Seizures
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
    % [ANALYSIS-SETTING AS-1] 'Sz': every seizure counts once. 'Pt': seizures are averaged within each
    % patient first (uses the patient numbers in the variable "combo", see DS-4).
    type = 'Sz'; %Seizure based analysis
 %  type = 'Pt'; %Patient based analysis
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
    % [ANALYSIS-SETTING AS-5] How power is expressed relative to the baseline (formulas: see below).
    analysis = 'FC+lin'; %fractional power change + linear (no) transform
%     analysis = 'FC+log'; %fractional power change + log transform
%     analysis = 'F+lin'; %fractional power + linear (no) transform
%     analysis = 'F+log'; %fractional power + log transform
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
end
% [DATASET-SPECIFIC DS-1] No folder is set anywhere in this script: data.mat, the Excel files and the
% dataPower*.mat files are all read from, and saved to, the MATLAB current folder.
if exist('dataStore','var')
    data = dataStore;
end
if exist('data','var')
    clearvars -except data complete which removeArtft statData type focus errBars vali analysis;
elseif ~complete
    clearvars -except complete which removeArtft statData type focus errBars vali analysis
    load data;  
end
% Layout of "data". Step 1 saves 5 columns; this block adds two empty columns (power, change from
% baseline) and 8 more, giving 15 columns:
%   {n,1} file name   {n,2} EEG (channels x samples)   {n,3} power   {n,4} change from baseline
%   {n,5} EDF header   {n,6} EEG start date (dd.mm.yy)   {n,7} EEG start time (hh.mm.ss)
%   {n,8}-{n,11} seizure start date, start time, end date, end time (from Excel)
%   {n,12} / {n,13} seizure start / end sample   {n,14} onset side   {n,15} sampling rate (Hz)
if ~complete && size(data,2) ~= 15
    data = [data(:,1:2) cell(size(data,1),2) data(:,3:end)];
    data(1,3:4) = {'Power of EEG' 'Fractional Change of EEG'};
    data(1,end+1:end+8) = {'Sz Start Date' 'Sz Start Time' 'Sz End Date' 'Sz End Time' 'Start Index' 'End Index' 'Lateralization' 'Frequency'};
    dataStore = data;
elseif ~complete
    dataStore = data;
end
if focus
    foc = '_res=1s';
else
    foc = '_res=10s';
end

% parameters
% [ANALYSIS-SETTING AS-2] Time windows, in seconds: dt = bin length, tneg = baseline before seizure
% onset, tpos = time after onset that is kept. Many later lines also hard-code 30, 180 and 65 (see
% AS-6), so changing tneg or tpos here is not enough by itself.
dt = 1; tneg = 30; tpos = 180;
% [ANALYSIS-SETTING AS-4] ft = true uses the FFT (below). ft = false uses MATLAB's bandpower()
% (Signal Processing Toolbox). ft only matters when removeArtft = false.
ft = true; %fft
% [ANALYSIS-SETTING AS-3] Frequency bands in Hz: delta, theta, alpha, beta, gamma, high gamma
% (50-58 and 62-115 with the FFT, a gap around 60 Hz; the bandpower path uses 50-115), ultra gamma.
% A band whose lower edge is above half the sampling rate comes out as NaN. The 3rd dimension of the
% power arrays is these 7 bands in this order; many loops below use 7, and a few use only the first 5.
delta = [0.5 4]; theta = [4 8]; alpha = [8 13]; beta = [13 25]; 
gamma = [25 50]; high = [50 58 62 115]; ultra = [50 75];

% [DATASET-SPECIFIC DS-1, DS-2] Workbook file names and sheet numbers. The files must be in the current
% folder. Sheet 1 = per-seizure information, sheet 2 = artifacts, sheet 4 = frontal-lobe electrode
% groups. Sheet 3 is a reference sheet and is not read. Column layouts: see the README.
% changing between testing a small group of patients to all patients
if which == 1
    [~,~,raw] = xlsread('Test.xlsx',1); name = 'All'; %all data
    [~,~,dataElecHal] = xlsread('Test.xlsx',4);
elseif which == 2
    [~,~,raw] = xlsread('TestSpared.xlsx',1); %spared/maintained cases
    [~,~,dataElecHal] = xlsread('TestSpared.xlsx',4);
    name = 'Spa';
    % [DATASET-SPECIFIC DS-3, DS-4] Hard-coded: data has 52 rows (51 seizures + 1 header row), and the
    % row numbers below pick the spared seizures out of it. Replace them with the rows of YOUR group.
    if ~complete && exist('data','var') && size(data,1) == 52
        data = data([1 5:7 9 15:17 19:20 23:24 27:36 41 49:50],:);  %spared/maintained
    elseif ~complete && (~exist('data','var') || size(data,1) ~= 10)
        load data
        data = data([1 5:7 9 15:17 19:20 23:24 27:36 41 49:50],:);  %spared/maintained
    end
elseif which == 3
    [~,~,raw] = xlsread('TestImpai.xlsx',1); %impaired cases
    [~,~,dataElecHal] = xlsread('TestImpai.xlsx',4);
    name = 'Imp';
    % [DATASET-SPECIFIC DS-3, DS-4] Same as above for the impaired seizures (52 rows; row numbers below).
    if ~complete && exist('data','var') && size(data,1) == 52
        data = data([1:4 8 10:14 18 21:22 25:26 37:40 42:48 51:52],:); %impaired
    elseif ~complete && (~exist('data','var') || size(data,1) ~= 10)
        load data
        data = data([1:4 8 10:14 18 21:22 25:26 37:40 42:48 51:52],:); %impaired
    end
end
if removeArtft
    if which == 1
        [~,~,rawRemove] = xlsread('Test.xlsx',2); %cell array of electrodes to remove
    elseif which == 2
        [~,~,rawRemove] = xlsread('TestSpared.xlsx',2); %cell array of electrodes to remove
    elseif which == 3
        [~,~,rawRemove] = xlsread('TestImpai.xlsx',2); %cell array of electrodes to remove
    end
    % [DATASET-SPECIFIC DS-2] Artifact sheet columns used: 2 = EDF file name, 8 and 9 = artifact start
    % and end time, 10 = electrode index (':' = all electrodes), 11 = frequency band (':' = all, 1-7 = one
    % band). Row 1 of the sheet is a header.
    remove = rawRemove(2:end,[2 8:9 10:11]); %[filename start end electrodeIndex FreqIndex]
end

% To test on a few seizures, keep the header row (row 1) plus the rows you want, for example:
% data = data([1 5:8],:);

eegFCend = {'Name', 'eegFC', 'Starts&Ends'};

if ~complete
    % [DATASET-SPECIFIC DS-5] 16 brain regions, right side first, then left side: MF medial frontal,
    % LF lateral frontal, OF orbital frontal, LT lateral temporal, MT medial temporal, LP lateral
    % parietal, MP medial parietal, O occipital. Columns 3-18 of these tables follow this order, which
    % must match columns 8-23 of sheet 1 of the workbook.
    dataElec = {'Filename' 'Localization' 'RMF' 'RLF' 'ROF' 'RLT' 'RMT' 'RLP' 'RMP' 'RO' 'LMF' 'LLF' 'LOF' 'LLT' 'LMT' 'LLP' 'LMP' 'LO'};
    dataLocal = {'Filename' 'Localization' 'RMF' 'RLF' 'ROF' 'RLT' 'RMT' 'RLP' 'RMP' 'RO' 'LMF' 'LLF' 'LOF' 'LLT' 'LMT' 'LLP' 'LMP' 'LO'};
    eegHistBase = {'Filename' 'Localization' 'RMF' 'RLF' 'ROF' 'RLT' 'RMT' 'RLP' 'RMP' 'RO' 'LMF' 'LLF' 'LOF' 'LLT' 'LMT' 'LLP' 'LMP' 'LO'};
    eegHistSz = {'Filename' 'Localization' 'RMF' 'RLF' 'ROF' 'RLT' 'RMT' 'RLP' 'RMP' 'RO' 'LMF' 'LLF' 'LOF' 'LLT' 'LMT' 'LLP' 'LMP' 'LO'};
    indexes = [-1 0 1 2];
    for i = 2:size(data,1)
        display(['#' num2str(i-1) ': ' data{i,1}])
        eeg = data{i,2};

        % [DATASET-SPECIFIC DS-2] The EDF file name in column 2 of sheet 1 must be identical to the file
        % name stored in data{n,1}. Data rows start at row 3 of the sheet.
        % detect row in excel sheet
        xlsR = 0;
        for j = 3:size(raw,1)
            if strcmp(raw{j,2},data{i,1})
                xlsR = j;
            end
        end
        if xlsR == 0;
           error('not finding excel row') 
        end

        % [DATASET-SPECIFIC DS-2] Sheet 1 columns: 1 patient name, 3-6 seizure start date, start time,
        % end date, end time, 7 onset side (L or R), 8-23 electrode indices for the 16 regions.
        % update data variables
        eegFCend{i,1} = raw{xlsR,1}; %Patient Name
        data{i,8} = raw{xlsR,3}; %Start Date
        data{i,9} = raw{xlsR,4}; %Start Time
        data{i,10} = raw{xlsR,5}; %End Date
        data{i,11} = raw{xlsR,6}; %End Time
        data{i,14} = raw{xlsR,7}; %lateralization
        % [DATASET-SPECIFIC DS-8] The sampling rate is taken from the first channel; all channels are
        % assumed to share it (as in Step 1).
        data{i,15} = data{i,5}.frequency(1); hz = data{i,5}.frequency(1); %frequency
        dataElec{i,1} = data{i,1}; %filename
        dataLocal{i,1} = data{i,1}; %filename
        eegHistBase{i,1} = data{i,1}; %filename
        eegHistSz{i,1} = data{i,1}; %filename
        dataElec{i,2} = raw{xlsR,7}; %lateralization
        dataLocal{i,2} = raw{xlsR,7}; %lateralization
        eegHistBase{i,2} = raw{xlsR,7}; %lateralization
        eegHistSz{i,2} = raw{xlsR,7}; %lateralization
        % [DATASET-SPECIFIC DS-2, DS-5] Each cell holds MATLAB text such as [1:3 7:10], turned into a vector
        % with eval. The numbers are row numbers of the EEG matrix data{n,2}, i.e. the channel order of the EDF.
        dataElec(i,3:18) = raw(xlsR,8:23); %electrode indices
        for j = 3:18
            dataElec{i,j} = eval(dataElec{i,j});
        end
        % [DATASET-SPECIFIC DS-2, DS-3] Sheet 4 is read BY POSITION (sheet row i+1), not by file name, and 54
        % is hard-coded for 51 seizures. The rows of sheet 4 must be in the same order as the rows of data.
        if i+1 < 54
            dataElecHal{i+1,14} = eval(dataElecHal{i+1,14});
            dataElecHal{i+1,15} = eval(dataElecHal{i+1,15});
        end

        % [DATASET-SPECIFIC DS-7] The EDF header date must read dd.mm.yy and is assumed to be in the 2000s
        % ('20' is added to the year). The seizure date from Excel must arrive as text that datenum can read
        % (for example 1/15/2020) and the time as a fraction of a day, as xlsread returned them on the
        % original setup. (An Excel serial number would be accepted by datenum but give a wrong date.)
        % start and end index determination
        a = 6; d = 7; e = 8; f = 9; g = 10; h = 11; 
        eegS = datenum([str2num(['20' data{i,a}(7:8)]) str2num(data{i,a}(4:5)) str2num(data{i,a}(1:2)) str2num(data{i,d}(1:2)) str2num(data{i,d}(4:5)) str2num(data{i,d}(7:8))]);
        szS = datenum(data{i,e}) + data{i,f};
        szE = datenum(data{i,g}) + data{i,h};
        startInd = (szS - eegS).*24.*60.*60.*hz;
        data{i,12} = startInd;
        % Artifact times (sheet 2) are time-of-day values added to the seizure start date, so artifacts are
        % assumed to fall on the same calendar day as the seizure start.
        if removeArtft
            remSpec = {}; ii = [];
            for iiR = 1:size(remove,1)
                if strcmp(remove{iiR,1},data{i,1})
                    ii = [ii iiR];
                end
            end
            clearvars notAll
            for iii = ii
                remSpec = [remSpec; [{datenum(data{i,e})+remove{iii,2}} ...
                    {datenum(data{i,e})+remove{iii,3}} remove{iii,4} ...
                    remove{iii,5}]];
                remSpec{find(iii==ii),1} = (remSpec{find(iii==ii),1} - eegS).*24.*60.*60.*hz;
                remSpec{find(iii==ii),2} = ((remSpec{find(iii==ii),2} - eegS).*24.*60.*60.*hz)-1;
                if ~exist('notAll','var') && ~strcmp(remSpec{find(iii==ii),3},':')
                    notAll = find(iii==ii);
                    notAllSave = find(iii==ii);
                end
            end
            % NOTE: notAll / notAllSave are only set when a seizure has at least one artifact row for a single
            % electrode. If ALL of a seizure's artifact rows are ':' (all electrodes), they are set to false here,
            % and the all-electrode rows are then not applied in the loop below (the tests n < notAllSave fail).
            if exist('notAll','var')
                [~,ind] = sort(cell2mat(remSpec(notAll:end,1))); remSpec = remSpec([(1:notAll-1)'; ind+notAll-1],:);
                [~,ind] = sort(cell2mat(remSpec(notAll:end,3))); remSpec = remSpec([(1:notAll-1)'; ind+notAll-1],:);
                n = 1; 
            else
                notAll = false; notAllSave = false;
            end    
        end
        endInd = (szE - eegS).*24.*60.*60.*hz;
        data{i,13} = endInd;
        if endInd > size(eeg,2)
            endInd = size(eeg,2);
        end

        % power analysis of the EEG
        eegP = [];
        vec = [startInd:hz*(-dt):1];
        vec = vec(end:-1:1);
        vec = [vec(1:end-1) startInd:hz*dt:size(eeg,2)];
        vec = vec(1:end-1); b = 3; eegP = [];
        for j = 1:size(eeg,1)
            disp(['#' num2str(i-1) ' - ' num2str(j) '/' num2str(size(eeg,1))])
            past1 = false; past2 = false; n = 1; dFreq = false; tFreq = false; 
            aFreq = false; bFreq = false; gFreq = false; hFreq = false; uFreq = false;  
            for k = vec
                last = k+hz*dt-1;
                if k == vec(end) && last > size(eeg,2);   
                    last = size(eeg,2);
                end
                if removeArtft
                    if past1 && k > remSpec{notAll,2}
                        notAll = notAll + 1;
                    end
                    if past2 && k > remSpec{n,2}
                        n = n + 1;
                    end
                    past1 = false; past2 = false; dFreq = false; tFreq = false; 
                    aFreq = false; bFreq = false; gFreq = false; hFreq = false; uFreq = false;  
                    if k == vec(end)
                        if notAll && notAll <= size(remSpec,1) && (k <= remSpec{notAll,1} || ...
                                k <= remSpec{notAll,2}) && j == remSpec{notAll,3}
                            if remSpec{notAll,4} == ':'
                                eegP(j,k==vec,1) = nan;
                                eegP(j,k==vec,2) = nan;
                                eegP(j,k==vec,3) = nan;
                                eegP(j,k==vec,4) = nan;
                                eegP(j,k==vec,5) = nan;
                                eegP(j,k==vec,6) = nan;
                                eegP(j,k==vec,7) = nan;
                                past1 = true;
                            elseif remSpec{notAll,4} == 1 
                                eegP(j,k==vec,1) = nan;
                                dFreq = true;
                            elseif remSpec{notAll,4} == 2
                                eegP(j,k==vec,2) = nan;
                                tFreq = true;
                            elseif remSpec{notAll,4} == 3
                                eegP(j,k==vec,3) = nan;
                                aFreq = true;
                            elseif remSpec{notAll,4} == 4
                                eegP(j,k==vec,4) = nan;
                                bFreq = true;
                            elseif remSpec{notAll,4} == 5
                                eegP(j,k==vec,5) = nan;
                                gFreq = true;
                            elseif remSpec{notAll,4} == 6
                                eegP(j,k==vec,6) = nan;
                                hFreq = true;
                            elseif remSpec{notAll,4} == 7
                                eegP(j,k==vec,7) = nan;
                                uFreq = true;
                            end
                            if i == 0; [j datevec(datenum([str2num(['20' data{i,6}(7:8)])...
                                    str2num(data{i,6}(4:5)) str2num(data{i,6}(1:2))...
                                    str2num(data{i,7}(1:2)) str2num(data{i,7}(4:5))+(k/hz/60-mod(k/hz/60,1))...
                                    str2num(data{i,7}(7:8))+mod(k/hz,60)]))]
                            end
                        end
                        if n < notAllSave && (k <= remSpec{n,1} || k <= remSpec{n,2})...
                                && strcmp(':',num2str(remSpec{n,3}))
                            if remSpec{n,4} == ':'
                                eegP(j,k==vec,1) = nan;
                                eegP(j,k==vec,2) = nan;
                                eegP(j,k==vec,3) = nan;
                                eegP(j,k==vec,4) = nan;
                                eegP(j,k==vec,5) = nan;
                                eegP(j,k==vec,6) = nan;
                                eegP(j,k==vec,7) = nan;
                                past2 = true;
                            elseif remSpec{n,4} == 1 
                                eegP(j,k==vec,1) = nan;
                                dFreq = true;
                            elseif remSpec{n,4} == 2
                                eegP(j,k==vec,2) = nan;
                                tFreq = true;
                            elseif remSpec{n,4} == 3
                                eegP(j,k==vec,3) = nan;
                                aFreq = true;
                            elseif remSpec{n,4} == 4
                                eegP(j,k==vec,4) = nan;
                                bFreq = true;
                            elseif remSpec{n,4} == 5
                                eegP(j,k==vec,5) = nan;
                                gFreq = true;
                            elseif remSpec{n,4} == 6
                                eegP(j,k==vec,6) = nan;
                                hFreq = true;
                            elseif remSpec{n,4} == 7
                                eegP(j,k==vec,7) = nan;
                                uFreq = true;
                            end
                            if i == 0; [0 datevec(datenum([str2num(['20' data{i,6}(7:8)])...
                                    str2num(data{i,6}(4:5)) str2num(data{i,6}(1:2))...
                                    str2num(data{i,7}(1:2)) str2num(data{i,7}(4:5))+(k/hz/60-mod(k/hz/60,1))...
                                    str2num(data{i,7}(7:8))+mod(k/hz,60)]))]
                            end
                        end
                    else
                        if notAll && notAll <= size(remSpec,1) && ((k <= remSpec{notAll,1} && ... 
                                vec(find(k == vec)+1) >= remSpec{notAll,1}) || (vec(find(k == vec)+1)...
                                >= remSpec{notAll,1} && k <= remSpec{notAll,2}) || (k <= remSpec{notAll,2} ...
                                && vec(find(k == vec)+1) >= remSpec{notAll,2})) && j == remSpec{notAll,3}
                            if remSpec{notAll,4} == ':'
                                eegP(j,k==vec,1) = nan;
                                eegP(j,k==vec,2) = nan;
                                eegP(j,k==vec,3) = nan;
                                eegP(j,k==vec,4) = nan;
                                eegP(j,k==vec,5) = nan;
                                eegP(j,k==vec,6) = nan;
                                eegP(j,k==vec,7) = nan;
                                past1 = true;
                            elseif remSpec{notAll,4} == 1 
                                eegP(j,k==vec,1) = nan;
                                dFreq = true;
                            elseif remSpec{notAll,4} == 2
                                eegP(j,k==vec,2) = nan;
                                tFreq = true;
                            elseif remSpec{notAll,4} == 3
                                eegP(j,k==vec,3) = nan;
                                aFreq = true;
                            elseif remSpec{notAll,4} == 4
                                eegP(j,k==vec,4) = nan;
                                bFreq = true;
                            elseif remSpec{notAll,4} == 5
                                eegP(j,k==vec,5) = nan;
                                gFreq = true;
                            elseif remSpec{notAll,4} == 6
                                eegP(j,k==vec,6) = nan;
                                hFreq = true;
                            elseif remSpec{notAll,4} == 7
                                eegP(j,k==vec,7) = nan;
                                uFreq = true;
                            end
                            if i == 0; [j datevec(datenum([str2num(['20' data{i,6}(7:8)])...
                                    str2num(data{i,6}(4:5)) str2num(data{i,6}(1:2))...
                                    str2num(data{i,7}(1:2)) str2num(data{i,7}(4:5))+(k/hz/60-mod(k/hz/60,1))...
                                    str2num(data{i,7}(7:8))+mod(k/hz,60)]))]
                            end
                        end
                        if n < notAllSave && ((k <= remSpec{n,1} && vec(find(k == vec)+1) >= remSpec{n,1})...
                                || (vec(find(k == vec)+1) >= remSpec{n,1} && k <= remSpec{n,2}) ||...
                                (k <= remSpec{n,2} && vec(find(k == vec)+1) >= remSpec{n,2}))...
                                && strcmp(':',num2str(remSpec{n,3}))
                            if remSpec{n,4} == ':'
                                eegP(j,k==vec,1) = nan;
                                eegP(j,k==vec,2) = nan;
                                eegP(j,k==vec,3) = nan;
                                eegP(j,k==vec,4) = nan;
                                eegP(j,k==vec,5) = nan;
                                eegP(j,k==vec,6) = nan;
                                eegP(j,k==vec,7) = nan;
                                past2 = true;
                            elseif remSpec{n,4} == 1 
                                eegP(j,k==vec,1) = nan;
                                dFreq = true;
                            elseif remSpec{n,4} == 2
                                eegP(j,k==vec,2) = nan;
                                tFreq = true;
                            elseif remSpec{n,4} == 3
                                eegP(j,k==vec,3) = nan;
                                aFreq = true;
                            elseif remSpec{n,4} == 4
                                eegP(j,k==vec,4) = nan;
                                bFreq = true;
                            elseif remSpec{n,4} == 5
                                eegP(j,k==vec,5) = nan;
                                gFreq = true;
                            elseif remSpec{n,4} == 6
                                eegP(j,k==vec,6) = nan;
                                hFreq = true;
                            elseif remSpec{n,4} == 7
                                eegP(j,k==vec,7) = nan;
                                uFreq = true;
                            end
                            if i == 0; [0 datevec(datenum([str2num(['20' data{i,6}(7:8)])...
                                    str2num(data{i,6}(4:5)) str2num(data{i,6}(1:2))...
                                    str2num(data{i,7}(1:2)) str2num(data{i,7}(4:5))+(k/hz/60-mod(k/hz/60,1))...
                                    str2num(data{i,7}(7:8))+mod(k/hz,60)]))]
                            end
                        end
                    end
                    if ~past1 & ~past2
                        L = size(eeg(j,k:last),2);
                        Y = fft(eeg(j,k:last),[],2);
                        P2 = abs(Y/L);
                        P1 = P2(1:L/2+1);
                        P1(2:end-1) = 2*P1(2:end-1);
                        f = hz*(0:(L/2))/L;
                        % NOTE: the lines for bands 6 and 7 below test gFreq, not hFreq / uFreq. A
                        % frequency-specific artifact exclusion of band 6 or 7 therefore has no effect, and
                        % excluding band 5 also skips bands 6 and 7 for that bin (left at 0, not NaN). Bands 1-5 are not affected.
                        if ~dFreq; eegP(j,k==vec,1) = mean(P1(f>=delta(1)&f<=delta(2))); end
                        if ~tFreq; eegP(j,k==vec,2) = mean(P1(f>=theta(1)&f<=theta(2))); end
                        if ~aFreq; eegP(j,k==vec,3) = mean(P1(f>=alpha(1)&f<=alpha(2))); end
                        if ~bFreq; eegP(j,k==vec,4) = mean(P1(f>=beta(1)&f<=beta(2))); end
                        if ~gFreq; eegP(j,k==vec,5) = mean(P1(f>=gamma(1)&f<=gamma(2))); end
                        if ~gFreq; eegP(j,k==vec,6) = mean(P1(f>=high(1)&f<=high(2) | f>=high(3)&f<=high(4))); end
                        if ~gFreq; eegP(j,k==vec,7) = mean(P1(f>=ultra(1)&f<=ultra(2))); end
                    end
                else
                    if ~ft
                        %bandpower function
                        eegP(j,k==vec,1) = bandpower(eeg(j,k:last),hz,delta);
                        eegP(j,k==vec,2) = bandpower(eeg(j,k:last),hz,theta);
                        eegP(j,k==vec,3) = bandpower(eeg(j,k:last),hz,alpha);
                        eegP(j,k==vec,4) = bandpower(eeg(j,k:last),hz,beta);
                        eegP(j,k==vec,5) = bandpower(eeg(j,k:last),hz,gamma);
                        eegP(j,k==vec,6) = bandpower(eeg(j,k:last),hz,[high(1) high(4)]);
                        eegP(j,k==vec,7) = bandpower(eeg(j,k:last),hz,ultra);
                    elseif ft
                        %fft function
                        L = size(eeg(j,k:last),2);
                        Y = fft(eeg(j,k:last),[],2);
                        P2 = abs(Y/L);
                        P1 = P2(1:L/2+1);
                        P1(2:end-1) = 2*P1(2:end-1);
                        f = hz*(0:(L/2))/L;
                        eegP(j,k==vec,1) = mean(P1(f>=delta(1)&f<=delta(2)));
                        eegP(j,k==vec,2) = mean(P1(f>=theta(1)&f<=theta(2)));
                        eegP(j,k==vec,3) = mean(P1(f>=alpha(1)&f<=alpha(2)));
                        eegP(j,k==vec,4) = mean(P1(f>=beta(1)&f<=beta(2)));
                        eegP(j,k==vec,5) = mean(P1(f>=gamma(1)&f<=gamma(2)));
                        eegP(j,k==vec,6) = mean(P1(f>=high(1)&f<=high(2) | f>=high(3)&f<=high(4)));
                        eegP(j,k==vec,7) = mean(P1(f>=ultra(1)&f<=ultra(2)));
                    end
                end
            end
        end
        data{i,b} = eegP;

        % [ANALYSIS-SETTING AS-2] Baseline = the tneg seconds before onset. The kept window ends tpos
        % seconds after onset.
        %updating base/start/end index for EEG Power Data
        ststartInd = startInd - tneg*hz;
        enendInd = startInd + tpos*hz;
        indexes(i,:) = [ststartInd startInd endInd enendInd];
        indexes(i,:) = indexes(i,:)./hz;
    %     ststartInd - 30s pre onset
    %     startInd - onset
    %     endInd - offset
    %     enendInd - 180s post onset
        if ststartInd <= 0
            ststartInd = 1;
        end
        if enendInd > size(eeg,2)
            enendInd = size(eeg,2);
        end
        Ind = size([startInd:hz*(-dt):1],2);
        endInd =  Ind + size([startInd:hz*dt:endInd],2)-2;
        enendInd =  Ind + size([startInd:hz*dt:enendInd],2)-2;
        ststartInd = Ind - size([startInd:hz*(-dt):ststartInd],2)+1;
        startInd = Ind;

        % [ANALYSIS-SETTING AS-5] baseline = mean of the baseline bins (NaN bins ignored), per electrode
        % and band. FC+lin: (power - baseline)/baseline. F+lin: power/baseline. The 'log' versions apply
        % log10 to the same ratio.
        % fractional change of the EEG Power
        c = 4; eegFC = [];
        baseline = eegP(:,ststartInd:startInd-1,:);
        for k = 1:size(eegP,3)
            base = [];
            for j = 1:size(baseline,1)
                vec = baseline(j,:,k);
                base(j,1) = mean(vec(~isnan(vec)),2);
            end
            if strcmp(analysis,'FC+lin')
                % (power-baseline)/baseline
                for j = 1:size(eegP,2)
                    eegFC(:,j,k) = (eegP(:,j,k) - base)./base;
                end
            elseif strcmp(analysis,'FC+log')
                % LOG10 (power-baseline)/baseline
                for j = 1:size(eegP,2)
                    eegFC(:,j,k) = log10((eegP(:,j,k) - base)./base);
                end
            elseif strcmp(analysis,'F+lin')
                % power/baseline
                for j = 1:size(eegP,2)
                    eegFC(:,j,k) = eegP(:,j,k)./base;
                end
            elseif strcmp(analysis,'F+log')
                % LOG10 power/baseline
                for j = 1:size(eegP,2)
                    eegFC(:,j,k) = log10(eegP(:,j,k)./base);
                end
            end
        end
        data{i,c} = eegFC;
        eegFCend{i,2} = eegFC;
        eegFCend{i,3} = [ststartInd startInd endInd enendInd];

        % sort fractional change data into localizations
        for j = 3:18
            dataLocal{i,j} = eegFC(dataElec{i,j},ststartInd:enendInd,:);
            eegHistBase{i,j} = eegFC(dataElec{i,j},ststartInd:startInd-1,:);
            eegHistSz{i,j} = eegFC(dataElec{i,j},startInd:endInd,:);
        end
        if i+1 < 54
            dataElecHal{i+1,16} = eegFC(dataElecHal{i+1,14},ststartInd:enendInd,:);
            dataElecHal{i+1,17} = eegFC(dataElecHal{i+1,15},ststartInd:enendInd,:);
        end
    end  
    % The results are saved so that the next run can use complete = true.
    if which == 1
        save dataPower.mat dataElec dataElecHal dataLocal eegHistBase eegHistSz eegFCend indexes '-v7.3'
    elseif which == 2
        save dataPowerSpa.mat dataElec dataElecHal dataLocal eegHistBase eegHistSz eegFCend indexes '-v7.3'
    elseif which == 3
        save dataPowerImp.mat dataElec dataElecHal dataLocal eegHistBase eegHistSz eegFCend indexes '-v7.3'
    end
else
    if which == 1
        load dataPower.mat
    elseif which == 2
        load dataPowerSpa.mat
    elseif which == 3
        load dataPowerImp.mat
    end
end


% After this block, dataLocal / eegHistBase / eegHistSz have: row 1 = average, row 2 = SEM (both filled
% in below), row 3 = one entry per seizure, row 4 = region labels, rows 5 onward = one row per seizure.
% Columns 3-18 are the 16 regions.
% set up dataLocal and eegHist variable
dataLocal = [cell(3,size(dataLocal,2));dataLocal]; eegHistBase = [cell(3,size(eegHistBase,2));eegHistBase]; eegHistSz = [cell(3,size(eegHistSz,2));eegHistSz];
dataLocal{1,2} = 'Average of Electrode Data'; eegHistBase{1,2} = 'Average of Electrode Data'; eegHistSz{1,2} = 'Average of Electrode Data'; 
dataLocal{2,2} = 'SEM of Electrode Data'; eegHistBase{2,2} = 'SEM of Electrode Data'; eegHistSz{2,2} = 'SEM of Electrode Data'; 
dataLocal{3,2} = 'All Electrode Data'; eegHistBase{3,2} = 'All Electrode Data'; eegHistSz{3,2} = 'All Electrode Data'; 

% [DATASET-SPECIFIC DS-6] Onset side is coded 'L' or 'R' (sheet 1, column 7). For left-onset seizures
% the right and left halves are swapped, so regions read ipsilateral (I) first, then contralateral (C).
% change R/L to I/C
for i = 5:size(dataLocal,1)
    if dataLocal{i,2} == 'L'
        temp = dataLocal(i,3:10);
        dataLocal(i,3:10) = dataLocal(i,11:18);
        dataLocal(i,11:18) = temp;
    end
end
dataLocal(4,3:18) = {'IMF','ILF','IOF','ILT','IMT','ILP','IMP','IO','CMF','CLF','COF','CLT','CMT','CLP','CMP','CO'};
for i = 5:size(eegHistBase,1)
    if eegHistBase{i,2} == 'L'
        temp = eegHistBase(i,3:10);
        eegHistBase(i,3:10) = eegHistBase(i,11:18);
        eegHistBase(i,11:18) = temp;
    end
end
eegHistBase(4,3:18) = {'IMF','ILF','IOF','ILT','IMT','ILP','IMP','IO','CMF','CLF','COF','CLT','CMT','CLP','CMP','CO'};
for i = 5:size(eegHistSz,1)
    if eegHistSz{i,2} == 'L'
        temp = eegHistSz(i,3:10);
        eegHistSz(i,3:10) = eegHistSz(i,11:18);
        eegHistSz(i,11:18) = temp;
    end
end
eegHistSz(4,3:18) = {'IMF','ILF','IOF','ILT','IMT','ILP','IMP','IO','CMF','CLF','COF','CLT','CMT','CLP','CMP','CO'};

% [DATASET-SPECIFIC DS-2, DS-3] Frontal onset region from TestSzOnset.xlsx, column 8: text that contains
% 'MF', 'LF' and/or 'OF' (medial / lateral / orbital frontal). Read here BY POSITION for 51 seizures
% (hard-coded).
if which == 1
    spaSz = eegHistSz(:,1:5);
    [~,~,raw0] = xlsread('TestSzOnset.xlsx',1);
    onset = raw0(2:end,8);
    spaSz(4,6:7) = {'Onset', 'Outside Onset'};
    for i = 1:51
        if any(strfind(onset{i},'MF'))
            spaSz{i+4,6} = spaSz{i+4,3};
        else
            spaSz{i+4,7} = spaSz{i+4,3}; 
        end
        if any(strfind(onset{i},'LF'))
            spaSz{i+4,6} = [spaSz{i+4,6}; spaSz{i+4,4}];
        else
            spaSz{i+4,7} = [spaSz{i+4,7}; spaSz{i+4,4}];
        end
        if any(strfind(onset{i},'OF'))
            spaSz{i+4,6} = [spaSz{i+4,6}; spaSz{i+4,5}];
        else
            spaSz{i+4,7} = [spaSz{i+4,7}; spaSz{i+4,5}];
        end
    end
end

% [DATASET-SPECIFIC DS-2] Here TestSzOnset.xlsx is matched to the data BY FILE NAME (column 2).
spaSzTC = dataLocal(:,1:5);
[~,~,raw0] = xlsread('TestSzOnset.xlsx',1);
onset = raw0(2:end,[8 2]);
spaSzTC(4,6:7) = {'Onset', 'Outside Onset'};
mask = [];
for i = 1:size(onset,1)
    
    for ii = 5:size(spaSzTC,1)
        if strcmp(onset{i,2},spaSzTC{ii,1})
            mask(i,1) = true;
        end
    end
end
if length(mask) < size(onset,1)
    mask(i,1) = false;
end
mask = logical(mask);
onset = onset(mask,1);

% [DATASET-SPECIFIC DS-3] Hard-coded row ranges of sheet 4: 3:53 = 51 seizures (all), 3:26 = 24 (spared),
% 3:29 = 27 (impaired).
if which == 1
    spaSzTC(5:end,6:7) = dataElecHal(3:53,16:17);
elseif which == 2
    spaSzTC(5:end,6:7) = dataElecHal(3:26,16:17);
elseif which == 3
    spaSzTC(5:end,6:7) = dataElecHal(3:29,16:17);
end

indexes(indexes(:,1) < 0,1) = 1; indexes(1,1) = -1;
diffInd = indexes(2:end,2) - indexes(2:end,1);

% concatenate data all together
for i = 5:size(dataLocal,1)
    for j = 3:size(dataLocal,2)
        R = size(dataLocal{i,j},1);
        if R ~= 0
            for k = 1:7
                s = 30 - round(diffInd(i-4,1));
                if k == 1 && i ~= 5
                    if size(dataLocal{i,j},2) > size(dataLocal{3,j},2)
                        dataLocal{3,j} = [dataLocal{3,j}; nan(1,size(dataLocal{3,j},2),7)];
                        dataLocal{3,j} = [dataLocal{3,j} nan(size(dataLocal{3,j},1),size(dataLocal{i,j},2)-size(dataLocal{3,j},2),7)];
                    else
                        dataLocal{3,j} = [dataLocal{3,j}; nan(1,size(dataLocal{3,j},2),7)];
                    end
                end
                for J = (s+1):(size(dataLocal{i,j},2)+s)
                    vec = dataLocal{i,j}(:,J-s,k);
                    dataLocal{3,j}(i-4,J,k) = mean(vec(~isnan(vec)));
                end
            end
        else
            if size(dataLocal{i,j},2) > size(dataLocal{3,j},2)
                dataLocal{3,j} = [dataLocal{3,j}; nan(1,size(dataLocal{3,j},2),7)];
                dataLocal{3,j} = [dataLocal{3,j} nan(size(dataLocal{3,j},1),size(dataLocal{i,j},2)-size(dataLocal{3,j},2),7)];
            else
                dataLocal{3,j} = [dataLocal{3,j}; nan(1,size(dataLocal{3,j},2),7)];
            end
        end
    end
end
for i = 5:size(eegHistBase,1)
    for j = 3:size(eegHistBase,2)
        R = size(eegHistBase{i,j},1); R1 = size(eegHistBase{3,j},1); 
        if R ~= 0
            for k = 1:7
                vec = eegHistBase{i,j}(:,:,k);
                eegHistBase{3,j}(R1+1,1,k) = mean(vec(~isnan(vec)));
            end
        end
    end
end
for i = 5:size(eegHistSz,1)
    for j = 3:size(eegHistSz,2)
        R = size(eegHistSz{i,j},1); R1 = size(eegHistSz{3,j},1);
        if R ~= 0
            for k = 1:7
                vec = eegHistSz{i,j}(:,:,k);
                eegHistSz{3,j}(R1+1,1,k) = mean(vec(~isnan(vec)));
            end
        end
    end
end
if which == 1
    for i = 5:size(spaSz,1)
        for j = 3:size(spaSz,2)
            R = size(spaSz{i,j},1); R1 = size(spaSz{3,j},1);
            if R ~= 0
                for k = 1:7
                    vec = spaSz{i,j}(:,:,k);
                    spaSz{3,j}(R1+1,1,k) = mean(vec(~isnan(vec)));
                end
            end
        end
    end
end

% fix data to gather data by seizure or patient
% [DATASET-SPECIFIC DS-3, DS-4] One row per seizure, in the same order as the rows of data (51 rows here).
% Column 1: 1 = impaired, 2 = spared. Column 2: patient number. Seizures of the same patient must be
% listed next to each other and the number must increase. Replace this table with the one for YOUR
% cohort. The number 51 is also hard-coded in the lines that follow (DS-3).
combo = [1 1;1 1;1 2;2 3;2 3;2 4;1 5;2 6;1 6;1 6;1 7;1 7;1 8;2 9;2 9;2 9;1 10;2 11;2 11;1 11;1 11;2 12;2 12;1 13;1 13;2 14;2 14;2 14;2 14;2 15;2 15;2 15;2 15;2 16;2 16;1 17;1 18;1 18;1 19;2 19;1 21;1 21;1 21;1 21;1 22;1 22;1 22;2 23;2 23;1 24;1 25];
if strcmp(type,'Pt')
    if which == 1
        mask = (1:51)';
        combo = combo(mask,2);
    elseif which == 2
        mask = find(combo(:,1) == 2);
        combo = combo(mask,2);
    elseif which == 3
        mask = find(combo(:,1) == 1);
        combo = combo(mask,2);
    end
    [store,ind] = unique(combo);
    ind(:,2) = ind(:,1) + 1; ind(:,3) = ind(:,1) + 2; ind(:,4) = ind(:,1) + 3;
    ind(:,5) = ind(:,1) + 4; ind(:,6) = ind(:,1) + 5; ind(:,7) = ind(:,1) + 6;
    mask = zeros(size(ind,1),size(ind,2));
    for i = 2:size(ind,1)
        mask(i-1,:) = ind(i-1,:) < ind(i); 
    end
    mask(end,:) = ind(end,:) <= size(combo,1); 
    ind = ind.*mask; mask = sum(ind,1) > 0; ind = ind(:,mask);
elseif which == 1 && strcmp(type,'Sz')
    combo = (1:51)';
elseif which == 2 && strcmp(type,'Sz')
    combo = find(combo(:,1) == 2);
elseif which == 3 && strcmp(type,'Sz')
    combo = find(combo(:,1) == 1);
end
if strcmp(type,'Pt')
    store = [];
    for j = 3:18
        display(['dataLocal - ' num2str(j-2) '/16'])
        if size(dataLocal{3,j},1) < ind(end,1)
            vec = ind(:,1);
            new = ind(vec<size(dataLocal{3,j},1),:);
            change = size(ind,1) - size(new,1);
        else
            change = 0;
        end
        for i = (ind(:,1))'
            for I = 1:(size(ind,1)-change)
                for J = 1:size(ind,2)
                    if ind(I,J) ~= 0
                        first = ind(I,1); last = ind(I,J);
                    end
                end
                for jj = 1:size(dataLocal{3,j},2)
                    for k = 1:7
                        vec = dataLocal{3,j}(first:last,jj,k);
                        if all(isnan(vec))
                            store(I,jj,k) = nan;
                        else
                            store(I,jj,k) = mean(vec(~isnan(vec)),1);
                        end
                    end
                end
            end
        end
        dataLocal{3,j} = store;
    end
end

if strcmp(type,'Pt')
    for j = 3:18
        store = [];
        display(['eegHistSz - ' num2str(j-2) '/16'])
        for i = 5:size(eegHistSz,1)
            if isempty(eegHistSz{i,j})
                eegHistSz{3,j} = [eegHistSz{3,j}(1:i-5,:,:); nan(1,1,7); eegHistSz{3,j}(i-4:end,:,:)];
            end
        end
        for i = (ind(:,1))'
            for I = 1:size(ind,1)
                for J = 1:size(ind,2)
                    if ind(I,J) ~= 0
                        first = ind(I,1); last = ind(I,J);
                    end
                end
                for jj = 1:size(eegHistSz{3,j},2)
                    for k = 1:7
                        vec = eegHistSz{3,j}(first:last,jj,k);
                        if all(isnan(vec))
                            store(I,jj,k) = nan;
                        else
                            store(I,jj,k) = mean(vec(~isnan(vec)),1);
                        end
                    end
                end
            end
        end
        eegHistSz{3,j} = store;
    end
end
    
% solve average and sem while changing the fractional change into a percentage
for j = 3:size(dataLocal,2)
    R = size(dataLocal{3,j},1); C = size(dataLocal{3,j},2);
    for i = 1:C
        for k = 1:7
            vec = dataLocal{3,j}(:,i,k).*100;
            dataLocal{1,j}(k,i) = mean(vec(~isnan(vec)));
            dataLocal{2,j}(k,i) = std(vec(~isnan(vec)))/sqrt(length(vec(~isnan(vec))));
        end
    end
end
% Note: rows 1-2 (average and SEM) of eegHistBase, eegHistSz and spaSz cover only the first 5 bands; row 3 has all 7.
for j = 3:size(eegHistBase,2)
    R = size(eegHistBase{3,j},1);
    if R ~= 0
        for k = 1:5
            vec = eegHistBase{3,j}(:,1,k);
            eegHistBase{1,j}(k,1) = mean(vec(~isnan(vec)));
            eegHistBase{2,j}(k,1) = std(vec(~isnan(vec)))/sqrt(length(vec(~isnan(vec))));
        end
    end
end
for j = 3:size(eegHistSz,2)
    R = size(eegHistSz{3,j},1);
    if R ~= 0
        for k = 1:5
            vec = eegHistSz{3,j}(:,1,k);
            eegHistSz{1,j}(k,1) = mean(vec(~isnan(vec)));
            eegHistSz{2,j}(k,1) = std(vec(~isnan(vec)))/sqrt(length(vec(~isnan(vec))));
        end
    end
end
if which == 1
    for j = 3:size(spaSz,2)
        R = size(spaSz{3,j},1);
        if R ~= 0
            for k = 1:5
                vec = spaSz{3,j}(:,1,k);
                spaSz{1,j}(k,1) = mean(vec(~isnan(vec)));
                spaSz{2,j}(k,1) = std(vec(~isnan(vec)))/sqrt(length(vec(~isnan(vec))));
            end
        end
    end
end

% [ANALYSIS-SETTING AS-6] Time-course arrays. focus = true keeps 1-second resolution; focus = false
% averages 10-second bins (the 10 is hard-coded). The offsets j-31 and j-26.5 place time 0 at seizure
% onset for tneg = 30.
% individualize data to be able to graph
dataEnd = []; time = [];
for i = 3:18
    if size(dataLocal{1,i},1) == 0
        dataEnd = [dataEnd; nan(11,(tpos+tneg)/dt/10)];
    else
        power = []; sem = [];
        for j = 1:10:size(dataLocal{1,i},2)
            if focus
                if j+9 > size(dataLocal{1,i},2)
                    power = [power dataLocal{1,i}(:,j:end)];
                    sem = [sem dataLocal{2,i}(:,j:end)];
                else
                    power = [power dataLocal{1,i}(:,j:j+9)];
                    sem = [sem dataLocal{2,i}(:,j:j+9)];
                end
                if length(time) == 0 || j-31 > time(end)
                    time = [time j-31:j-22];
                end
            else
                if j+9 > size(dataLocal{1,i},2)
                    power = [power mean(dataLocal{1,i}(:,j:end),2)];
                    sem = [sem mean(dataLocal{2,i}(:,j:end),2)];
                else
                    power = [power mean(dataLocal{1,i}(:,j:j+9),2)];
                    sem = [sem mean(dataLocal{2,i}(:,j:j+9),2)];
                end
                if length(time) == 0 || j-31 > time(end)
                    time = [time j-26.5];
                end
            end
        end
        if size(power,2) > size(dataEnd,2)
            dataEnd = [[dataEnd nan(size(dataEnd,1),size(power,2)-size(dataEnd,2))]; [power;sem;nan(1,size(power,2))]];
        elseif size(power,2) == size(dataEnd,2)
            dataEnd = [dataEnd; [power;sem;nan(1,size(power,2))]];
        elseif size(power,2) < size(dataEnd,2)
            dataEnd = [dataEnd; [[power;sem;nan(1,size(power,2))] nan(11,size(dataEnd,2)-size(power,2))]];
        end
    end
end

% [DATASET-SPECIFIC DS-5] main(4,:) below is a hard-coded layout for the 16 regions (17 columns).
%% Determine the seizure length icon for x-axis
indexes = indexes(:,3) - indexes(:,2);
main = [];
main(4,:) = [0 1 2 5 6 9 10 13 14 3 4 7 8 11 12 15 16];
main(5:size(indexes,1)+4,1) = indexes; main(3,1) = size(indexes,1);
for j = 3:size(dataLocal,2)
    main(3,j-1) = size(indexes,1);
    main(5:size(indexes,1)+4,j-1) = indexes;
    for i = 5:size(dataLocal,1)
        if isempty(dataLocal{i,j})
            main(i+1,j-1) = nan;
            main(3,j-1) = main(3,j-1) - 1;
        end
    end
end
for j = 1:17
    vec = main(6:end,j);
    main(1,j) = mean(vec(~isnan(vec)));
    main(2,j) = std(vec(~isnan(vec)))/sqrt(main(3,j));
end

%% Onset and Offset Alligning
%
% [ANALYSIS-SETTING AS-6] Epoch lengths are hard-coded here and in the following sections: 30 s baseline
% before onset, 180 s after onset, and 65 s (5 s + post-ictal) aligned to seizure offset, and later the
% array widths 211, 216 and 280. If tneg or tpos change, all of these must change.
eegFCend(1,4:8) = {'Pre-Baseline', 'Baseline', 'Seizure', 'PostIctal (to 180)', 'Ending of EEG'};
for i = 2:size(eegFCend,1)
    eegFCend{i,4} = eegFCend{i,2}(:,1:eegFCend{i,3}(1)-1,:);
    eegFCend{i,5} = eegFCend{i,2}(:,eegFCend{i,3}(1):eegFCend{i,3}(2)-1,:);
    eegFCend{i,6} = eegFCend{i,2}(:,eegFCend{i,3}(2):eegFCend{i,3}(3)-1,:);
    eegFCend{i,7} = eegFCend{i,2}(:,eegFCend{i,3}(3):eegFCend{i,3}(4)-1,:);
    eegFCend{i,8} = eegFCend{i,2}(:,eegFCend{i,3}(4):end,:);
end

%
onOffGraphData = eegFCend(:,[1:3 5:7]);
onOffGraphData{1,6} = '5s + PostIctal';
for i = 2:size(eegFCend,1)
    if size(onOffGraphData{i,5},2) >= 180
        onOffGraphData{i,5} = onOffGraphData{i,5}(:,1:180,:);
    else
        onOffGraphData{i,5} = onOffGraphData{i,5}(:,1:end,:);
    end
    onOffGraphData{i,6} = [onOffGraphData{i,5}(:,end-4:end,:) onOffGraphData{i,6}];
    if size(onOffGraphData{i,6},2) >= 65
        onOffGraphData{i,6} = onOffGraphData{i,6}(:,1:65,:);
    else
        onOffGraphData{i,6} = onOffGraphData{i,6}(:,1:end,:);
    end
end

%
% [DATASET-SPECIFIC DS-5] The 16 region labels, ipsilateral (I) first, then contralateral (C).
labels = {'IMF','ILF','IOF','ILT','IMT','ILP','IMP','IO','CMF','CLF','COF','CLT','CMT','CLP','CMP','CO'};
onOffGraphData = [[cell(1,3) {30 180 65}];onOffGraphData];
for j = 7:3:54
    onOffGraphData(1,j) = labels(1);
    onOffGraphData(2,j:j+2) = onOffGraphData(2,4:6);
    if ~isempty(labels)
        labels = labels(2:end);
    end
end

%
for i = 3:size(onOffGraphData,1)
    for j = 1:16
        [r c z] = size(onOffGraphData{i,4}(dataElec{i-1,j+2},:,:));
        if c ~= 30
            onOffGraphData{i,((j-1)*3)+7} = [nan(r,30-c,7) onOffGraphData{i,4}(dataElec{i-1,j+2},:,:)];
        else
            onOffGraphData{i,((j-1)*3)+7} = onOffGraphData{i,4}(dataElec{i-1,j+2},:,:);
        end
        onOffGraphData{i,((j-1)*3)+8} = onOffGraphData{i,5}(dataElec{i-1,j+2},:,:);
        onOffGraphData{i,((j-1)*3)+9} = onOffGraphData{i,6}(dataElec{i-1,j+2},:,:);
    end
end

%
% [DATASET-SPECIFIC DS-3] last = 4 + number of seizures: 55 (51 all), 28 (24 spared), 31 (27 impaired).
if which == 1
    last = 55;
elseif which == 2
    last = 28;
elseif which == 3
    last = 31;
end
for i = 5:last
    if strfind('L',dataLocal{i,2})
        onOffGraphData(i-2,7:54) = [onOffGraphData(i-2,31:54) onOffGraphData(i-2,7:30)];
    end
end

%
onOffHist = mat2cell(zeros(1,54),1,ones(1,54));
onOffGraphData = [cell(3,size(onOffGraphData,2)); onOffGraphData];

[~,~,raw0] = xlsread('TestSzOnset.xlsx',1);
onset = raw0(2:end,[8 2]);

points = onOffGraphData(6:size(onOffGraphData,1),3);
spaSzTC(4,6:7) = {'Onset', 'Outside Onset'};
spaSzTC(4,8) = {'Onset Baseline'};
spaSzTC(4,9:10) = onOffGraphData(5,5:6);
spaSzTC(4,11) = {'Outside Onset Baseline'};
spaSzTC(4,12:13) = onOffGraphData(5,5:6);

for cc = 5:size(spaSzTC,1)
    if points{cc-4}(3) > points{cc-4}(4);
        points{cc-4}(3) = points{cc-4}(4);
    end
    spaSzTC{cc,8} = spaSzTC{cc,6}(:,1:points{cc-4}(2)-points{cc-4}(1),:);
    spaSzTC{cc,9} = spaSzTC{cc,6}(:,31:31+points{cc-4}(3)-points{cc-4}(2),:);
    spaSzTC{cc,10} = spaSzTC{cc,6}(:,end-(points{cc-4}(4)-points{cc-4}(3))+1:end,:);
    spaSzTC{cc,11} = spaSzTC{cc,7}(:,1:points{cc-4}(2)-points{cc-4}(1),:);
    spaSzTC{cc,12} = spaSzTC{cc,7}(:,31:31+points{cc-4}(3)-points{cc-4}(2),:);
    spaSzTC{cc,13} = spaSzTC{cc,7}(:,end-(points{cc-4}(4)-points{cc-4}(3))+1:end,:);
end

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

 for rr = 5:size(spaSzTC,1)
    for cc = 3:13
        if size(spaSzTC{rr,cc},2) < size(spaSzTC{3,cc},2)
            temp = [spaSzTC{rr,cc} nan(size(spaSzTC{rr,cc},1),size(spaSzTC{3,cc},2)-size(spaSzTC{rr,cc},2),7)];
            spaSzTC{3,cc}(rr-4,:,:) = nanmean(temp,1).*100;
        elseif size(spaSzTC{rr,cc},2) > size(spaSzTC{3,cc},2)
            temp = [spaSzTC{3,cc} nan(size(spaSzTC{3,cc},1),size(spaSzTC{rr,cc},2)-size(spaSzTC{3,cc},2),7)];
            spaSzTC{3,cc} = temp;
            spaSzTC{3,cc}(rr-4,:,:) = nanmean(spaSzTC{rr,cc},1).*100;
        else
            spaSzTC{3,cc}(rr-4,:,:) = nanmean(spaSzTC{rr,cc},1).*100;
        end
    end
end
spaSzTC{3,10} = spaSzTC{3,10}(:,1:65,:);
spaSzTC{3,13} = spaSzTC{3,13}(:,1:65,:);

if strcmp(type,'Pt')
    for j = 3:13
        store = [];
        display(['spaSzTC - ' num2str(j-2) '/11'])
        for i = (ind(:,1))'
            for I = 1:size(ind,1)
                for J = 1:size(ind,2)
                    if ind(I,J) ~= 0
                        first = ind(I,1); last = ind(I,J);
                    end
                end
                for jj = 1:size(spaSzTC{3,j},2)
                    for k = 1:7
                        vec = spaSzTC{3,j}(first:last,jj,k);
                        if all(isnan(vec))
                            store(I,jj,k) = nan;
                        else
                            store(I,jj,k) = mean(vec(~isnan(vec)),1);
                        end
                    end
                end
            end
        end
        spaSzTC{3,j} = store;
    end
end

for cc = 3:13
    spaSzTC{1,cc} = squeeze(nanmean(spaSzTC{3,cc},1))';
    smpSiz = size(spaSzTC{3,cc},1)-sum(isnan(spaSzTC{3,cc}),1);
    spaSzTC{2,cc} = squeeze(nanstd(spaSzTC{3,cc},1)./sqrt(smpSiz))';
    if cc == 9 || cc == 12
        if size(spaSzTC{1,cc},2)<180
            spaSzTC{1,cc} = [spaSzTC{1,cc} nan(size(spaSzTC{1,cc},1),180-size(spaSzTC{1,cc},2))];
            spaSzTC{2,cc} = [spaSzTC{2,cc} nan(size(spaSzTC{2,cc},1),180-size(spaSzTC{2,cc},2))];
        end
    end
end

spaSzTCOnsetRegion = spaSzTC;
power1 = [spaSzTC{1,8} spaSzTC{1,9} nan(7,10) spaSzTC{1,10}];
power2 = [spaSzTC{1,11} spaSzTC{1,12} nan(7,10) spaSzTC{1,13}];
sem1 = [spaSzTC{2,8} spaSzTC{2,9} nan(7,10) spaSzTC{2,10}];
sem2 = [spaSzTC{2,11} spaSzTC{2,12} nan(7,10) spaSzTC{2,13}];
spaSzTC = spaSzTC(:,1:7); spaSzTC(1:2,8:9) = [{power1} {power2}; {sem1} {sem2}];

dataEndTC = [];
for i = [3:7 0 8:9 0] 
    if i == 0
        dataEndTC(end+1:end+15,:) = [mean(dataEndTC(end-29:end-23,:),1);...
            nan(5,size(dataEndTC,2)); mean(dataEndTC(end-14:end-8,:),1);...
            mean(dataEndTC(end-22:end-16,:),1); nan(5,size(dataEndTC,2));...
            mean(dataEndTC(end-7:end-1,:),1); nan(1,size(dataEndTC,2))];
    else
        if size(spaSzTC{1,i},1) == 0
            dataEndTC = [dataEndTC; nan(15,(tpos+tneg)/dt/10)];
        else
            power = []; sem = [];
            for j = 1:10:size(spaSzTC{1,i},2)
                if focus
                    if j+9 > size(spaSzTC{1,i},2)
                        power = [power spaSzTC{1,i}(:,j:end)];
                        sem = [sem spaSzTC{2,i}(:,j:end)];
                    else
                        power = [power spaSzTC{1,i}(:,j:j+9)];
                        sem = [sem spaSzTC{2,i}(:,j:j+9)];
                    end
                else
                    if j+9 > size(spaSzTC{1,i},2)
                        power = [power mean(spaSzTC{1,i}(:,j:end),2)];
                        sem = [sem mean(spaSzTC{2,i}(:,j:end),2)];
                    else
                        power = [power mean(spaSzTC{1,i}(:,j:j+9),2)];
                        sem = [sem mean(spaSzTC{2,i}(:,j:j+9),2)];
                    end
                end
            end
            if size(power,2) > size(dataEndTC,2)
                dataEndTC = [[dataEndTC nan(size(dataEndTC,1),size(power,2)-size(dataEndTC,2))]; [power;sem;nan(1,size(power,2))]];
            elseif size(power,2) == size(dataEndTC,2)
                dataEndTC = [dataEndTC; [power;sem;nan(1,size(power,2))]];
            elseif size(power,2) < size(dataEndTC,2)
                dataEndTC = [dataEndTC; [[power;sem;nan(1,size(power,2))] nan(11,size(dataEndTC,2)-size(power,2))]];
            end
        end
    end
end

for i = 6:size(onOffGraphData,1)
    for j = 7:size(onOffGraphData,2)
        if i == 6 && mod(j-1,3) == 0
            onOffGraphData{3,j} = nan(size(onOffGraphData,1)-5,30,7);
        elseif i == 6 && mod(j-1,3) == 1
            onOffGraphData{3,j} = nan(size(onOffGraphData,1)-5,180,7);
        elseif i == 6 && mod(j-1,3) == 2
            onOffGraphData{3,j} = nan(size(onOffGraphData,1)-5,65,7);
        end
        if ~isempty(onOffGraphData{i,j})
            for J = 1:size(onOffGraphData{i,j},2)
                for k = 1:7
                    onOffGraphData{3,j}(i-5,J,k) = nanmean(onOffGraphData{i,j}(:,J,k));
                end
            end
        end
    end
end

if strcmp(type,'Pt')
    for j = 7:54
        store = [];
        display(['onOffGraphData - ' num2str(j-6) '/48'])
        for i = (ind(:,1))'
            for I = 1:size(ind,1)
                for J = 1:size(ind,2)
                    if ind(I,J) ~= 0
                        first = ind(I,1); last = ind(I,J);
                    end
                end
                for jj = 1:size(onOffGraphData{3,j},2)
                    for k = 1:7
                        vec = onOffGraphData{3,j}(first:last,jj,k);
                        if all(isnan(vec))
                            store(I,jj,k) = nan;
                        else
                            store(I,jj,k) = mean(vec(~isnan(vec)),1);
                        end
                    end
                end
            end
        end
        onOffGraphData{3,j} = store;
    end
end

for j = 7:size(onOffGraphData,2)
    onOffHist{j} = size(onOffGraphData{3,j},1) - round(mean(sum(isnan(onOffGraphData{3,j})),3));
end

%
for c = 7:54
    for j = 1:size(onOffGraphData{3,c},2)
        temp = [];
        for i = 1:size(onOffGraphData{3,c},1)
            if any(~isnan(onOffGraphData{3,c}(i,j,:)))
                temp = [temp; onOffGraphData{3,c}(i,j,:)];
            end
        end
        if length(temp) == 0
            temp = nan;
        end
        onOffGraphData{1,c}(1,j,1:7) = nanmean(temp,1);
        onOffGraphData{2,c}(1,j,1:7) = std(temp)/sqrt(size(temp,1));
    end
end

%
% [ANALYSIS-SETTING AS-6] Hard-coded column layout: 1-30 baseline, 31-211 after onset, 216-280 around
% seizure offset.
onOffDataEnd = [];
n = size(onOffDataEnd,1);
for j = 7:3:54
    if length(onOffGraphData{1,j}) > 0
        for k = 1:7
            onOffDataEnd(n+k,1:30) = [nan(1,30-size(onOffGraphData{1,j}(:,:,k),2)) onOffGraphData{1,j}(:,:,k)];
            onOffDataEnd(n+k,31:211) = [onOffGraphData{1,j+1}(:,:,k) nan(1,181-size(onOffGraphData{1,j+1}(:,:,k),2))];
            onOffDataEnd(n+k,216:280) = [onOffGraphData{1,j+2}(:,:,k) nan(1,65-size(onOffGraphData{1,j+2}(:,:,k),2))];
            onOffDataEnd(n+7+k,1:30) = [nan(1,30-size(onOffGraphData{2,j}(:,:,k),2)) onOffGraphData{2,j}(:,:,k)];
            onOffDataEnd(n+7+k,31:211) = [onOffGraphData{2,j+1}(:,:,k) nan(1,181-size(onOffGraphData{2,j+1}(:,:,k),2))];
            onOffDataEnd(n+7+k,216:280) = [onOffGraphData{2,j+2}(:,:,k) nan(1,65-size(onOffGraphData{2,j+2}(:,:,k),2))];
        end
        onOffDataEnd(:,211:216) = nan; %onOffDataEnd(:,31:39) = nan;
    else
        onOffDataEnd = [onOffDataEnd; nan(14,280)];
    end
    onOffDataEnd = [onOffDataEnd; nan(1,280)];
    n = size(onOffDataEnd,1);
end
onOffDataEnd = onOffDataEnd.*100; temp = []; Col = size(onOffDataEnd,2); row = size(onOffDataEnd,1);
for j = 1:10:Col %[1 10:10:col]
    col = size(temp,2);
    if focus
        if j+9 > size(onOffDataEnd,2)
            for J = j:size(onOffDataEnd,2)
                for i = 1:row
                    temp(i,col+J-j+1) = onOffDataEnd(i,J);
                end
            end
        else
            for J = j:j+9
                for i = 1:row
                    temp(i,col+J-j+1) = onOffDataEnd(i,J);
                end
            end
        end
    else
        if j+9 > size(onOffDataEnd,2)
            for i = 1:row
                line = onOffDataEnd(i,j:end);
                temp(i,col+1) = nanmean(line(~isnan(onOffDataEnd(i,j:end))),2);
            end
        else
            for i = 1:row
                line = onOffDataEnd(i,j:j+9);
                temp(i,col+1) = nanmean(line(~isnan(onOffDataEnd(i,j:j+9))),2);
            end
        end
    end
end
onOffDataEnd = temp;

%% barConsensus

% 16 regions x 3 epochs (baseline, seizure, post-ictal) = 48 columns, plus 4 label columns = 52.
bars = [cell(5,52);[cell(2,4); onOffGraphData(5,[1 4:6])] onOffGraphData(3:5,7:54); onOffGraphData(6:end,[1 4:6]) cell(size(onOffGraphData,1)-5,48)];
bars{7,4} = 'Region'; bars{6,4} = 'All Data'; 
bars{5,4} = 'Avg across t by Pt'; bars{4,4} = 'Avg across t then Pt'; 
% Standard Deviation
bars{3,4} = 'STD over t'; bars{2,4} = 'SEM over t mean over pt'; 
bars{1,4} = 'Data to plot (region, avg, sem)';
for cc = 5:52
    bars{6,cc} = bars{6,cc}.*100;
    bars{5,cc} = squeeze(nanmean(bars{6,cc},2)); %mean by t
    bars{4,cc} = squeeze(nanmean(bars{5,cc},1)); %mean by time over pt
    for ff = 1:7
        sampSiz = size(bars{6,5},2) - sum(isnan(bars{6,5}(:,:,ff)),2);
        bars{3,cc}(ff,:) = nanstd(bars{6,cc}(:,:,ff)'); %Standard Deviation by time mean over pt
        bars{2,cc}(ff) = nanmean(nanstd(bars{6,cc}(:,:,ff)')./sqrt(sampSiz')); %Standard Error of the Mean by t mean over pt
    end
end
for ccc = 5:3:52
    bars{1,ccc} = bars{7,ccc};
    bars{1,ccc+1}(1:7,1:3) = [bars{4,ccc}' bars{4,ccc+1}' bars{4,ccc+2}'];
    bars{1,ccc+2}(1:7,1:3) = [bars{2,ccc}' bars{2,ccc+1}' bars{2,ccc+2}'];
end

% Results of every run are stored in barGraphData.mat (variable barConsensus), one slot for each
% combination of Sz/Pt, which (all / spared / impaired) and resolution (1 s / 10 s). The slot does not
% record which analysis (AS-5) or removeArtft setting was used, so re-running with another setting
% overwrites it. The other slots are kept.
if ~exist('barGraphData.mat'); 
    barConsensus = {'Sz/Pt','Sz','Sz','Sz','Sz','Sz','Sz','Pt','Pt','Pt','Pt','Pt','Pt';...
        'Spa/Imp','All','Spa','Imp','All','Spa','Imp','All','Spa','Imp','All','Spa','Imp';...
        'Resolution','1sec','1sec','1sec','10sec','10sec','10sec','1sec','1sec','1sec',...
        '10sec','10sec','10sec';'Data',[],[],[],[],[],[],[],[],[],[],[],[]};
    save barGraphData.mat barConsensus '-v7.3'
end
if ~exist('barConsensus','var'); load barGraphData.mat; end
%Type of Analysis
    %Focus/Time Resolution
        %Cohort Selection
% Layout of each barConsensus table written below: one column per seizure ('Sz') or per patient ('Pt'),
% plus a label column. For each of the 16 regions there are 48 rows: a baseline (preictal), a seizure
% (ictal) and a post-ictal block, each with avg-<band> (average over the time bins) and std-<band>
% (standard deviation over the time bins) for the 7 bands, in percent. 16 x 48 = 768 rows.
% [DATASET-SPECIFIC DS-5] 16 regions. Row 1 of the first region holds the seizure file names ('Sz') or
% patient names ('Pt'), so do not share barGraphData.mat (see README, Privacy note).
col = size(bars,1)-8;
store2 = [];
for c = 2:3:49
    store = [{[bars{1,c+3} '-preictal'];'avg-delta';'avg-theta';'avg-alpha';'avg-beta';...
        'avg-gamma';'avg-high';'avg-ultra';'std-delta';'std-theta';'std-alpha';'std-beta';...
        'std-gamma';'std-high';'std-ultra'};...
        {'';[bars{1,c+3} '-ictal'];'avg-delta';'avg-theta';'avg-alpha';'avg-beta';...
        'avg-gamma';'avg-high';'avg-ultra';'std-delta';'std-theta';'std-alpha';'std-beta';...
        'std-gamma';'std-high';'std-ultra'};...
        {'';[bars{1,c+3} '-postictal'];'avg-delta';'avg-theta';'avg-alpha';'avg-beta';...
        'avg-gamma';'avg-high';'avg-ultra';'std-delta';'std-theta';'std-alpha';'std-beta';...
        'std-gamma';'std-high';'std-ultra'};''];
    store = [store; cell(1,1)];
    if c == 2
        if strcmp(type,'Sz')
            store(1,2:col+1) = dataLocal(5:end,1)';
        elseif strcmp(type,'Pt')
            % [DATASET-SPECIFIC DS-2, DS-4] For 'Pt', the number of patient columns is counted here from the FIRST
            % WORD of the patient name (sheet 1, column A): consecutive seizures with the same first word count as
            % one patient. This count must equal the number of patients in "combo", or the table below will not fit.
            names = bars(9:end,1);
            mask = 1;
            for r = 2:size(names,1)
                if ~strcmpi(strtok(names(r-1,1)),strtok(names(r,1)))
                    mask = [mask; r];
                end
            end
            names = names(mask);
            col = size(mask,1);
            store(1,2:col+1) = names';
        end
    end
    
    
    store(2:8,2:col+1) = mat2cell(bars{5,c+3}',ones(7,1), ones(1,col));
    store(9:15,2:col+1) = mat2cell(bars{3,c+3},ones(7,1), ones(1,col));
    store(18:24,2:col+1) = mat2cell(bars{5,c+4}',ones(7,1), ones(1,col));
    store(25:31,2:col+1) = mat2cell(bars{3,c+4},ones(7,1), ones(1,col));
    store(34:40,2:col+1) = mat2cell(bars{5,c+5}',ones(7,1), ones(1,col));
    store(41:47,2:col+1) = mat2cell(bars{3,c+5},ones(7,1), ones(1,col));
    
    store2{1,((c-2)./3)+1} = store;
end
store3 = [];
for c = 1:16
    store3 = [store3; store2{1,c}];
end

if strcmp(type,'Sz')
    if focus
        if which == 1; barConsensus{4,2} = store3;
        elseif which == 2; barConsensus{4,3} = store3;
        elseif which == 3; barConsensus{4,4} = store3;
        end
    elseif ~focus
        if which == 1; barConsensus{4,5} = store3;
        elseif which == 2; barConsensus{4,6} = store3;
        elseif which == 3; barConsensus{4,7} = store3;
        end
    end
elseif strcmp(type,'Pt')
    if focus 
        if which == 1; barConsensus{4,8} = store3;
        elseif which == 2; barConsensus{4,9} = store3;
        elseif which == 3; barConsensus{4,10} = store3;
        end
    elseif ~focus
        if which == 1; barConsensus{4,11} = store3;
        elseif which == 2; barConsensus{4,12} = store3;
        elseif which == 3; barConsensus{4,13} = store3;
        end
    end
end
save barGraphData.mat barConsensus '-v7.3'