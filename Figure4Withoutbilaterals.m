% Figure4Withoutbilaterals.m
% -------------------------------------------------------------------------
% Step 3 of the analysis: time-course data for the Figure 4 plots (made in GraphPad Prism).
%
% This script does not read any EEG. It re-uses the band-power results that Step 2
% (quantAnalysis_noFigsWithoutBilaterals.m) saved for the SPARED and the IMPAIRED seizures and
%   1. regroups the 16 brain regions into four larger groups:
%        IF  = ipsilateral frontal          IEF = ipsilateral extra-frontal (temporal, parietal, occipital)
%        CF  = contralateral frontal        CEF = contralateral extra-frontal
%      and adds two frontal groups defined by the seizure onset: "Onset" (frontal electrodes involved in
%      the onset) and "Outside onset" (frontal electrodes not involved);
%   2. averages every group over seizures ('Sz') or over patients ('Pt'), in 10-second bins, for the
%      7 frequency bands, from 30 s before to 180 s after seizure onset (21 bins);
%   3. writes the numbers to Excel files for GraphPad Prism.
% It does this four times in a row (spared/seizures, impaired/seizures, spared/patients,
% impaired/patients) and puts the four results side by side.
%
% Inputs (all in the MATLAB current folder):
%   dataPowerSpa.mat, dataPowerImp.mat   made by Step 2 (run it with which = 2 and which = 3)
%   barGraphData.mat                     made by Step 2 (created empty here if it does not exist)
% Outputs (saved in the current folder):
%   LastExit.xlsx                        the numbers for Prism (the file you use)
%   fig3_Timecourses_data.xlsx           same numbers as percent change from baseline, plus sample
%                                        sizes and seizure durations (sheets 'N+SzTime' and 'All dataEnds')
%   fig3_Timecourses_data_log.xlsx       the same, as log10(power / baseline)
%   barGraphData.mat                     updated (slots Sz/Pt x Spa/Imp x 10 s, see README_Step3.md)
%
% HOW TO READ THE TAGS IN THIS FILE
%   [DATASET-SPECIFIC DS-n]  depends on the original dataset. Check it, and change it to match
%                            your own data before running.
%   [ANALYSIS-SETTING AS-n]  a choice made for the original analysis. Keep it, or change it on purpose.
% The numbers DS-n / AS-n match the tables in README_Step3.md (they are not the same as in README_Step2.md).
%
% Compared with the working copy, this file was tidied for publication. Removed: commented-out old code,
% the copy of the Step 2 power calculation (it only runs when complete = false, which does not work in
% this script), the Excel reads that were not used, blocks for "all seizures" (which = 1) that this
% script never runs, and calculations whose results were never written to a file (the 16-region
% dataEnd / onOffDataEnd arrays and the output / outputDataEnd accumulators). Nothing that feeds the
% output files was changed.
% -------------------------------------------------------------------------
% [ANALYSIS-SETTING AS-1] Must be the same setting that was used when Step 2 saved dataPowerSpa.mat / dataPowerImp.mat.
% The log10(x/100+1) transform written at the end is only correct for the fractional change 'FC+lin'.
analysis = 'FC+lin';
% complete, removeArtft, errBars and vali are not used in this script: the power calculation and the artifact
% removal are done in Step 2. They are kept only because the clearvars lists below name them.
complete = true; removeArtft = true; errBars = true;
vali = false; 
% [ANALYSIS-SETTING AS-1] focus = false gives 10-second bins (21 time points). Keep it false: the array
% ranges used for the output (AS-4) assume 21 bins.
focus = false; %onsetElec = true; 
% [DATASET-SPECIFIC DS-1] The four passes: a = 1 spared/Sz, 2 impaired/Sz, 3 spared/Pt, 4 impaired/Pt.
% which = 2 selects the spared and which = 3 the impaired seizures (two cohorts defined by the original study);
% type is 'Sz' (every seizure counts once) or 'Pt' (seizures of one patient are averaged first).
% With no cohorts, loop over one group only. The results of the four passes are appended side by side.
for a = 1:4
    if mod(a,2) == 0
        which = 3;
    elseif mod(a,2) == 1
        which = 2;
    end
    if a < 3
        type = 'Sz';
    elseif a > 2
        type = 'Pt';
    end
    %%
% Start from a clean MATLAB session (clear all). This line removes the variables left from the previous pass
% only when a variable called data exists, and this script never creates one.
if exist('data','var')
    clearvars -except data complete which removeArtft statData type focus errBars vali analysis output outputDataEnd outputLobe a  outputDataEndLobe;
end

% parameters
% [ANALYSIS-SETTING AS-2] Same time windows as Step 2: 1 s bins, 30 s baseline, 180 s after onset.
% The values 30, 180 and 65 are also typed into many lines below (see AS-3).
dt = 1; tneg = 30; tpos = 180;


eegFCend = {'Name', 'eegFC', 'Starts&Ends'};

% [DATASET-SPECIFIC DS-2] Loads the results saved by Step 2. The file names are typed here; which = 1 (all
% seizures) is not used in this script. This load brings in dataElec, dataElecHal, dataLocal, eegHistBase,
% eegHistSz, eegFCend and indexes.
    if which == 1
        load dataPower.mat
    elseif which == 2
        load dataPowerSpa.mat
    elseif which == 3
        load dataPowerImp.mat
    end


% set up dataLocal and eegHist variable
dataLocal = [cell(3,size(dataLocal,2));dataLocal]; eegHistBase = [cell(3,size(eegHistBase,2));eegHistBase]; eegHistSz = [cell(3,size(eegHistSz,2));eegHistSz];
dataLocal{1,2} = 'Average of Electrode Data'; eegHistBase{1,2} = 'Average of Electrode Data'; eegHistSz{1,2} = 'Average of Electrode Data'; 
dataLocal{2,2} = 'SEM of Electrode Data'; eegHistBase{2,2} = 'SEM of Electrode Data'; eegHistSz{2,2} = 'SEM of Electrode Data'; 
dataLocal{3,2} = 'All Electrode Data'; eegHistBase{3,2} = 'All Electrode Data'; eegHistSz{3,2} = 'All Electrode Data'; 

% [DATASET-SPECIFIC DS-7] Onset side is 'L' or 'R' (column 2 of dataLocal, from the Excel sheet in Step 2).
% For left-onset seizures the right and left halves are swapped, so regions read ipsilateral first.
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


spaSzTC = dataLocal(:,1:5);
spaSzTC(4,6:7) = {'Onset', 'Outside Onset'};

% [DATASET-SPECIFIC DS-3] Typed seizure counts: spared 24 (rows 3:26 of dataElecHal), impaired 27 (rows 3:29).
% Columns 16 and 17 hold the change from baseline of the frontal electrodes involved in the onset and
% of those not involved (made in Step 2 from sheet 4 of the workbook).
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

% fix data to gather data by seizure or patient
% [DATASET-SPECIFIC DS-4] combo has one row per seizure of the full cohort (51 rows, in the order of the rows in
% data): column 1 = group (1 impaired, 2 spared), column 2 = patient number. It is used for type = 'Pt' only,
% and it must agree with the patient grouping made from the names (DS-5). Replace it with your own table.
% [DATASET-SPECIFIC DS-3] The number of rows (51) is also typed in the which == 1 branches below.
combo = [1 1;1 1;1 2;2 3;2 3;2 4;1 5;2 6;1 6;1 6;1 7;1 7;1 8;2 9;2 9;2 9;1 10;2 11;2 11;1 11;1 11;2 12;2 12;1 13;1 13;2 14;2 14;2 14;2 14;2 15;2 15;2 15;2 15;2 16;2 16;1 17;1 18;1 18;1 19;2 19;1 20;1 20;1 20;1 20;1 21;1 21;1 21;2 22;2 22;1 23;1 24];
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
% [DATASET-SPECIFIC DS-6] The 16 regions: ipsilateral first (medial, lateral, orbital frontal; lateral, medial
% temporal; lateral, medial parietal; occipital), then the same 8 for the contralateral side.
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
% [DATASET-SPECIFIC DS-3] Typed number of table rows: 5:28 = 24 spared seizures, 5:31 = 27 impaired seizures.
if which == 1
    last = 55;
elseif which == 2
    last = 28;
elseif which == 3
    last = 31;
end
for i = 5:last
% strfind('L',x) is true only when x is 'L' (left onset): the left-onset seizures get their regions swapped
% [DATASET-SPECIFIC DS-7].
    if strfind('L',dataLocal{i,2})
        onOffGraphData(i-2,7:54) = [onOffGraphData(i-2,31:54) onOffGraphData(i-2,7:30)];
    end
end

%
onOffGraphData = [cell(3,size(onOffGraphData,2)); onOffGraphData];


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
% [ANALYSIS-SETTING AS-3] 65 = 5 s taken from the end of the seizure segment + 60 s after it (offset-aligned window).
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

% [ANALYSIS-SETTING AS-4] dataEndTC stacks blocks of 15 rows (7 band means, 7 band SEMs, 1 empty row): IMF, ILF, IOF,
% Onset, Outside onset, then three blocks of band-averaged rows, then two blocks from power1 / power2.
% Only rows 46:75 (Onset, Outside onset) are used further down. Do not reorder the list [3:7 0 8:9 0].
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


% This section also updates barGraphData.mat (the same slots Step 2 fills, here for 10 s bins: Sz spared = 6,
% Sz impaired = 7, Pt spared = 12, Pt impaired = 13 of barConsensus). Delete it if you do not want that.
%% barConsensus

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
    %%
% [DATASET-SPECIFIC DS-5] Seizures are assigned to patients from the FIRST FOUR CHARACTERS of the patient name
% (column A of the Excel sheet): consecutive rows with the same first four characters are one patient.
% Names shorter than four characters give an error, and two patients whose names start with the same four
% characters are merged. The same rule is used again in the lobe section. For type = 'Pt' the result must agree with combo (DS-4).
 samp = []; ind = 0;
    for r = 6:size(onOffGraphData,1)
        if strcmp(onOffGraphData{r,1}(1:4),onOffGraphData{r-1,1}(1:4))
            ind(r-4,1) = ind(r-5,1);
        else
            ind(r-4,1) = ind(r-5,1)+1;
        end
    end
    ind = ind(2:end);

    ind = [zeros(5,1); ind];
    
    %% lobe analysis
    
    %onOffGraphData
% Regroups the 16 regions into 4 lobe groups. Column 4 of onOffGraphDataLobe holds the window lengths (30, 180, 65).
    onOffGraphDataLobe = onOffGraphData;
    onOffGraphDataLobe = [onOffGraphDataLobe(:,1:6) cell(size(onOffGraphDataLobe,1),12)];
    onOffGraphDataLobe(5,7:size(onOffGraphDataLobe,2)) = repmat(onOffGraphDataLobe(5,4:6),1,4);
    onOffGraphDataLobe(4,7) = {'IF'}; onOffGraphDataLobe(4,10) = {'IEF'};
    onOffGraphDataLobe(4,13) = {'CF'}; onOffGraphDataLobe(4,16) = {'CEF'};
% [DATASET-SPECIFIC DS-6] Which of the 16 regions form each group, as column numbers of onOffGraphData
% (region k is in column 7 + 3*(k-1)). Change these if your regions differ.
% [ANALYSIS-SETTING AS-5] Grouping into frontal / extra-frontal and ipsilateral / contralateral is an analysis choice.
    inds = [7 10 13 nan nan; %IF
            16 19 22 25 28; %IEF
            31 34 37 nan nan; %CF
            40 43 46 49 52]; %CEF
    for r = 6:size(onOffGraphData,1)
        for c = 0:2
            for i = 1:size(inds,1)
                store = [];
                for j = 1:size(inds,2)
                    if ~isnan(inds(i,j))
                        store = [store; onOffGraphData{r,inds(i,j)+c}];
                    end
                end
                onOffGraphDataLobe{r,i*3+4+c} = store;
                if type == 'Sz'
                    if r == 6
                        onOffGraphDataLobe{3,i*3+4+c} = nan(size(onOffGraphData,1)-5,onOffGraphDataLobe{4,4+c},7);
                    end
                    onOffGraphDataLobe{3,i*3+4+c}(r-5,1:size(store,2),:) = nanmean(store,1);
                end
            end
        end
    end
    if type == 'Pt'
        for c = 7:size(onOffGraphDataLobe,2)
            for i = 1:max(ind)
                store = []; 
                for r = 6:size(onOffGraphDataLobe,1)
                    if mod(c,3) == 0
                        store2 = nan(size(onOffGraphDataLobe{r,c},1),onOffGraphDataLobe{4,mod(c,3)+6},7);
                    else
                        store2 = nan(size(onOffGraphDataLobe{r,c},1),onOffGraphDataLobe{4,mod(c,3)+3},7);
                    end
                    if ind(r) == i
                        store2(:,1:size(onOffGraphDataLobe{r,c},2),:) = onOffGraphDataLobe{r,c};
                    end
                    store = [store; store2];
                end
                if i == 1
                    onOffGraphDataLobe{3,c} = nan(max(ind),onOffGraphDataLobe{4,mod(c,3)+3},7);
                end
                onOffGraphDataLobe{3,c}(i,1:size(store,2),:) = nanmean(store,1);
            end
        end
    end
    %main
    inds = (inds - 7)/3+2;
    mainLobe = main(:,1);
    for i = 1:size(inds,1)
        mainLobe(:,i+1) = nanmean(main(:,~isnan(inds(i,:))),2);
    end
    %dataLocal
    dataLocalLobe = dataLocal;
    dataLocalLobe = [dataLocalLobe(:,1:2) cell(size(dataLocalLobe,1),4)];
    dataLocalLobe(4,3) = {'IF'}; dataLocalLobe(4,4) = {'IEF'};
% [please confirm] The label of column 5 reads 'IF' but this column is the contralateral frontal group (CF).
% It is only a label; no result depends on it.
    dataLocalLobe(4,5) = {'IF'}; dataLocalLobe(4,6) = {'CEF'};
    inds = inds+1;
    for r = 5:size(dataLocal,1)
        for i = 1:size(inds,1)
            store = [];
            for j = 1:size(inds,2)
                if ~isnan(inds(i,j))
                    store = [store; dataLocal{r,inds(i,j)}];
                end
            end
            dataLocalLobe{r,i+2} = store;
            if type == 'Sz'
                if r == 5
                    dataLocalLobe{3,i+2} = nan(size(dataLocal,1)-4,210,7);
                end
                dataLocalLobe{3,i+2}(r-4,1:size(store,2),:) = nanmean(store,1);
            end
        end
    end
    ind = ind(2:end);
    if type == 'Pt'
        for c = 3:size(dataLocalLobe,2)
            for i = 1:max(ind)
                store = []; 
                for r = 5:size(dataLocalLobe,1)
                    if ind(r) == i
                        store2 = nan(size(dataLocalLobe{r,c},1),210,7);
                        store2(:,1:size(dataLocalLobe{r,c},2),:) = dataLocalLobe{r,c};
                        store = [store; store2];
                    end
                end
                if i == 1
                    dataLocalLobe{3,c} = nan(max(ind),210,7);
                end
                dataLocalLobe{3,c}(i,1:size(store,2),:) = nanmean(store,1);
            end
        end
    end
    for j = 3:size(dataLocalLobe,2)
        R = size(dataLocalLobe{3,j},1); C = size(dataLocalLobe{3,j},2);
        for i = 1:C
            for k = 1:7
                vec = dataLocalLobe{3,j}(:,i,k).*100;
                dataLocalLobe{1,j}(k,i) = mean(vec(~isnan(vec)));
                dataLocalLobe{2,j}(k,i) = std(vec(~isnan(vec)))/sqrt(length(vec(~isnan(vec))));
            end
        end
    end
    %dataEnd
    dataEndLobe = []; time = [];
    for i = 3:size(dataLocalLobe,2)
        if size(dataLocalLobe{1,i},1) == 0
            dataEndLobe = [dataEndLobe; nan(11,(tpos+tneg)/dt/10)];
        else
            power = []; sem = [];
            for j = 1:10:size(dataLocalLobe{1,i},2)
                if focus
                    if j+9 > size(dataLocalLobe{1,i},2)
                        power = [power dataLocalLobe{1,i}(:,j:end)];
                        sem = [sem dataLocalLobe{2,i}(:,j:end)];
                    else
                        power = [power dataLocalLobe{1,i}(:,j:j+9)];
                        sem = [sem dataLocalLobe{2,i}(:,j:j+9)];
                    end
                    if length(time) == 0 || j-31 > time(end)
                        time = [time j-31:j-22];
                    end
                else
                    if j+9 > size(dataLocalLobe{1,i},2)
                        power = [power nanmean(dataLocalLobe{1,i}(:,j:end),2)];
                        sem = [sem nanmean(dataLocalLobe{2,i}(:,j:end),2)];
                    else
                        power = [power nanmean(dataLocalLobe{1,i}(:,j:j+9),2)];
                        sem = [sem nanmean(dataLocalLobe{2,i}(:,j:j+9),2)];
                    end
                    if length(time) == 0 || j-31 > time(end)
                        time = [time j-26.5];
                    end
                end
            end
            if size(power,2) > size(dataEndLobe,2)
                dataEndLobe = [[dataEndLobe nan(size(dataEndLobe,1),size(power,2)-size(dataEndLobe,2))]; [power;sem;nan(1,size(power,2))]];
            elseif size(power,2) == size(dataEndLobe,2)
                dataEndLobe = [dataEndLobe; [power;sem;nan(1,size(power,2))]];
            elseif size(power,2) < size(dataEndLobe,2)
                dataEndLobe = [dataEndLobe; [[power;sem;nan(1,size(power,2))] nan(11,size(dataEndLobe,2)-size(power,2))]];
            end
        end
    end
    
    %%
    samp = []; ind = 0;
    for r = 6:size(onOffGraphDataLobe,1)
        if strcmp(onOffGraphDataLobe{r,1}(1:4),onOffGraphDataLobe{r-1,1}(1:4))
            ind(r-4,1) = ind(r-5,1);
        else
            ind(r-4,1) = ind(r-5,1)+1;
        end
    end
    ind = ind(2:end);
    for j = 7:3:size(onOffGraphDataLobe,2)
        r = 6; n = zeros(size(onOffGraphDataLobe,1)-r+1,15);
        while r <= size(onOffGraphDataLobe,1)
            n(r-5,1:3) = n(r-5,1:3) + ~isempty(onOffGraphDataLobe{r,j});
            n(r-5,4:15) = n(r-5,4:15) + all([~isempty(onOffGraphDataLobe{r,j+1}) ~isempty(onOffGraphDataLobe{r,j+2})]);
            r = r + 1;
        end
        if strcmp(type,'Pt')
            N = zeros(1,15);
            for i = 1:max(ind)%size(n,1)
                N = N + max(n(ind==i,:),[],1);
            end
        else
            N = sum(n,1);
        end
        samp = [samp N'];
    end

    ind = [zeros(5,1); ind];
    N = [];
    for ii = 1:max(ind)%size(n,1)
        N(ii,:) = nanmean(mainLobe(ind==ii,2:end),1);
    end
    N = nanmean(N,1);
% [ANALYSIS-SETTING AS-4] Rows 46:75 of dataEndTC = the Onset and Outside onset blocks; 1:21 = the 21 ten-second bins
% (30 s + 180 s = 210 s / 10). 4 lobe groups + 2 onset groups x 15 rows = 90 rows per pass.
    dataEndRegion = [dataEndLobe;dataEndTC(46:75,1:21);];
    
    if a == 1
        outputDataEndLobe = dataEndRegion;
        outputLobe = [[samp(1,:) samp(1,1) samp(1,1)];[N N(1) N(1)]];
    else
        outputDataEndLobe(:,end+2:end+1+size(dataEndRegion,2)) = dataEndRegion;
        outputLobe(end+2:end+3,:) = [[samp(1,:) samp(1,1) samp(1,1)];[N N(1) N(1)]];
    end
end
% [ANALYSIS-SETTING AS-6] Output. Values are percent change from baseline; the _log file and LastExit.xlsx hold
% log10(x/100 + 1) = log10(power / baseline). Columns: 21 time bins per pass, one empty (0) column between passes.
% The SEM rows are transformed with the same formula, which is not a proper SEM on a log scale.
% LastExit.xlsx is the transpose: one row per time bin, one column per (group, band, mean/SEM). It has no headers.
xlswrite('fig3_Timecourses_data.xlsx',outputLobe,'N+SzTime','B8')
xlswrite('fig3_Timecourses_data_log.xlsx',outputLobe,'N+SzTime','B8')
xlswrite('fig3_Timecourses_data.xlsx',outputDataEndLobe,'All dataEnds','B2')
xlswrite('fig3_Timecourses_data_log.xlsx',log10(outputDataEndLobe/100+1),'All dataEnds','B2')

xlswrite('LastExit.xlsx',(log10(outputDataEndLobe/100+1))')
