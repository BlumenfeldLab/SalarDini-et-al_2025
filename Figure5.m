% Figure5.m
% -------------------------------------------------------------------------
% Step 5 of the analysis: data for the bar-graph (histogram) figure, made in GraphPad Prism.
%
% This script does not read any EEG and it does not read any Excel workbook. It re-uses the band-power
% results that Step 2 (quantAnalysis_noFigsWithoutBilaterals.m) saved and, for the spared and for the
% impaired seizures,
%   1. regroups the 16 brain regions into four larger groups (as in Step 3):
%        IF  = ipsilateral frontal          IEF = ipsilateral extra-frontal (temporal, parietal, occipital)
%        CF  = contralateral frontal        CEF = contralateral extra-frontal
%      and adds two frontal groups defined by the seizure onset: "in" (frontal electrodes involved in the
%      onset) and "out" (frontal electrodes not involved);
%   2. for every seizure (or patient) and every frequency band, averages the percent change from baseline
%      over three periods: before the seizure (baseline), during the seizure (ictal) and after it (post-ictal);
%   3. combines the groups into "all", "frontal", "extra-frontal", "onset" and "outside onset" and writes
%      one number per seizure (or per patient) to Excel, for the ictal and the post-ictal period.
% It does this six times in a row (all / spared / impaired cohort, each for seizures and for patients).
% Only the spared and the impaired passes feed the final Excel files.
%
% Inputs (all in the MATLAB current folder):
%   dataPower.mat, dataPowerSpa.mat, dataPowerImp.mat   made by Step 2 (run it with which = 1, 2 and 3)
% Outputs (saved in the current folder):
%   fig4_BarGraphs_data.xlsx        the numbers for Prism: sheet 'seizure' (one value per seizure) and sheet
%                                   'patient' (one value per patient), percent change from baseline
%   fig4_BarGraphs_data_log.xlsx    the same as log10(power / baseline)
%   barGraphDataLobe.mat            intermediate results of the six passes. It contains the seizure file names
%                                   and the patient names. Do NOT upload it to a public repository.
%
% HOW TO READ THE TAGS IN THIS FILE
%   [DATASET-SPECIFIC DS-n]  depends on the original dataset. Check it, and change it to match
%                            your own data before running.
%   [ANALYSIS-SETTING AS-n]  a choice made for the original analysis. Keep it, or change it on purpose.
% The numbers DS-n / AS-n match the tables in README_Step5.md (they are not the same as in the other READMEs).
%
% Compared with the working copy, this file was tidied for publication. Removed: commented-out old code,
% the copy of the Step 2 power calculation (it only runs when complete = false), the Excel workbooks that
% were read but not used, and calculations whose results were never used (time courses, the 16-region
% bar-graph table, the Step 3 style 'dataEnd' arrays and similar). Nothing that feeds the output files was
% changed in the part that is left.
% -------------------------------------------------------------------------

% [DATASET-SPECIFIC DS-1] The six passes. which = 1 all seizures, 2 spared, 3 impaired; type = 'Sz' (one
% value per seizure, passes 1-3) or 'Pt' (one value per patient, passes 4-6). "Spared" and "impaired" are the
% two groups of the original study. The final files only use which = 2 and which = 3: if you do not need
% the "all" results, you can write  for a = [2 3 5 6]  and skip DS-3 entries for which == 1.
for a = 1:6
    disp([num2str(a) ' time through'])

    %% Choose the cohort and load the Step 2 results
    if mod(a,3) == 0
        which = 3; %impaired
    elseif mod(a,3) == 1
        which = 1; %all
    elseif mod(a,3) == 2
        which = 2; %spared
    end
    if a < 4
        type = 'Sz';
    elseif a > 3
        type = 'Pt';
    end
    % [DATASET-SPECIFIC DS-2] The file names of the Step 2 results are typed here. They must be in the current
    % folder. Only the four variables this script needs are loaded:
    %   dataElec     electrode numbers of the 16 regions, per seizure
    %   dataElecHal  frontal onset / non-onset electrodes (columns 14-15) and their change from baseline (16-17)
    %   dataLocal    only its first two columns are used: seizure file name and onset side (L or R)
    %   eegFCend     change from baseline of every electrode and the bin numbers of baseline, onset, offset
    %                and 180 s after onset
    % Row 1 of each variable is a header, seizures start in row 2.
    if which == 1
        load dataPower.mat dataElec dataElecHal dataLocal eegFCend
    elseif which == 2
        load dataPowerSpa.mat dataElec dataElecHal dataLocal eegFCend
    elseif which == 3
        load dataPowerImp.mat dataElec dataElecHal dataLocal eegFCend
    end

    % Three empty rows are put on top, so that row 4 holds the header and the seizures start in row 5.
    % Only the file name (column 1) and the onset side (column 2) are needed from dataLocal.
    dataLocal = [cell(3,2); dataLocal(:,1:2)];
    % Table that will hold the onset / outside-onset results, one row per seizure (row 5 onward).
    spaSzTC = dataLocal(:,1:2);
    % [DATASET-SPECIFIC DS-3] Typed numbers of seizures: rows 3:53 of the sheet-4 table are the 51 seizures of
    % the original dataset (all), 3:26 the 24 spared and 3:29 the 27 impaired ones. In general: 3:(2 + number of seizures).
    if which == 1
    spaSzTC(5:end,6:7) = dataElecHal(3:53,16:17);
    elseif which == 2
    spaSzTC(5:end,6:7) = dataElecHal(3:26,16:17);
    elseif which == 3
    spaSzTC(5:end,6:7) = dataElecHal(3:29,16:17);
    end

    % Which seizure belongs to which patient (only needed for type = 'Pt').
    % [DATASET-SPECIFIC DS-3, DS-4] One row per seizure, in the same order as the rows of Step 2's results (51 rows here).
    % Column 1: 1 = impaired, 2 = spared. Column 2: patient number. Seizures of the same patient must be
    % listed next to each other and the number must increase. Replace this table with the one for YOUR
    % cohort. The number 51 (for which == 1) is also typed in the lines that follow (DS-3).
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
    end

    %% Cut every seizure into baseline, seizure and post-ictal
    %
    % [ANALYSIS-SETTING AS-1] The epoch lengths are typed into this script (here and further down): a 30 s baseline
    % before onset, at most 180 s after onset, and a post-ictal period of at most 65 s (the last 5 s of the seizure
    % plus the time after it). They must agree with the settings used in Step 2 (30 s baseline, 180 s after onset).
    % If you change them in Step 2, every 30, 180 and 65 below (lines marked AS-1) must change too.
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

    % [DATASET-SPECIFIC DS-6] The 16 region labels, ipsilateral (I) first, then contralateral (C): medial frontal,
    % lateral frontal, orbital frontal, lateral temporal, medial temporal, lateral parietal, medial parietal, occipital.
    labels = {'IMF','ILF','IOF','ILT','IMT','ILP','IMP','IO','CMF','CLF','COF','CLT','CMT','CLP','CMP','CO'};
    onOffGraphData = [[cell(1,3) {30 180 65}];onOffGraphData];
    for j = 7:3:54
    onOffGraphData(1,j) = labels(1);
    onOffGraphData(2,j:j+2) = onOffGraphData(2,4:6);
    if ~isempty(labels)
        labels = labels(2:end);
    end
    end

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

    % [DATASET-SPECIFIC DS-3] last = 4 + number of seizures: 55 (51 all), 28 (24 spared), 31 (27 impaired).
    if which == 1
    last = 55;
    elseif which == 2
    last = 28;
    elseif which == 3
    last = 31;
    end
    % [DATASET-SPECIFIC DS-7] The onset side is coded 'L' or 'R' (Step 2, column 7 of sheet 1). For left-onset seizures
    % the right and left halves are swapped, so that the 16 regions read ipsilateral (I) first, then contralateral (C).
    for i = 5:last
    if strfind('L',dataLocal{i,2})
        onOffGraphData(i-2,7:54) = [onOffGraphData(i-2,31:54) onOffGraphData(i-2,7:30)];
    end
    end

    % Three empty rows on top, so that row 4 holds the epoch lengths, row 5 the header and seizures start in row 6.
    onOffGraphData = [cell(3,size(onOffGraphData,2)); onOffGraphData];

    points = onOffGraphData(6:size(onOffGraphData,1),3);
    spaSzTC(4,6:7) = {'Onset', 'Outside Onset'};
    spaSzTC(4,8) = {'Onset Baseline'};
    spaSzTC(4,9:10) = onOffGraphData(5,5:6);
    spaSzTC(4,11) = {'Outside Onset Baseline'};
    spaSzTC(4,12:13) = onOffGraphData(5,5:6);

    % Onset / outside-onset groups (columns 8-13 of spaSzTC): onset baseline, ictal, post-ictal, then the same
    % three for the outside-onset electrodes. Each seizure is cut at its own onset and offset (points).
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

    % One entry per seizure and group: average over the electrodes, in percent (columns 8-13).
     for rr = 5:size(spaSzTC,1)
    for cc = 8:13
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
    for j = 8:13
        store = [];
        display(['spaSzTC - ' num2str(j-7) '/6'])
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

    spaSzTCOnsetRegion = spaSzTC;

    %% Patient number of every seizure (needed for the patient passes). Consecutive seizures with the same first
    % four characters of the patient name are one patient.
    % [DATASET-SPECIFIC DS-5] The same rule as in Step 3. Patient names must differ in their first four characters.
    ind = 0;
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
    onOffGraphDataLobe = onOffGraphData;
    onOffGraphDataLobe = [onOffGraphDataLobe(:,1:6) cell(size(onOffGraphDataLobe,1),12)];
    onOffGraphDataLobe(5,7:size(onOffGraphDataLobe,2)) = repmat(onOffGraphDataLobe(5,4:6),1,4);
    onOffGraphDataLobe(4,7) = {'IF'}; onOffGraphDataLobe(4,10) = {'IEF'};
    onOffGraphDataLobe(4,13) = {'CF'}; onOffGraphDataLobe(4,16) = {'CEF'};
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
    for i = 1:size(spaSzTCOnsetRegion,1)
        for j = 1:size(spaSzTCOnsetRegion,2)
            if strcmp(class(spaSzTCOnsetRegion{i,j}),'double') && ~isempty(spaSzTCOnsetRegion{i,j})
                spaSzTCOnsetRegion{i,j} = spaSzTCOnsetRegion{i,j}./100;
            end
        end
    end
    onOffGraphDataLobe = [onOffGraphDataLobe [cell(2,6); spaSzTCOnsetRegion(3,8:13);[{'IFin'} cell(1,2) {'IFout'} cell(1,2)];spaSzTCOnsetRegion(4:end,8:13)]];

%% Values per seizure (or patient) for every region group
    barsLobe = [cell(5,22);[cell(2,4); onOffGraphDataLobe(5,[1 4:6])] onOffGraphDataLobe(3:5,7:end); onOffGraphDataLobe(6:end,[1 4:6]) cell(size(onOffGraphDataLobe,1)-5,size(onOffGraphDataLobe,2)-6)];
    barsLobe{7,4} = 'Region'; barsLobe{6,4} = 'All Data';
    barsLobe{5,4} = 'Avg across t by Pt'; barsLobe{4,4} = 'Avg across t then Pt';
    % Standard Deviation
    barsLobe{3,4} = 'STD over t'; barsLobe{2,4} = 'SEM over t mean over pt';
    barsLobe{1,4} = 'Data to plot (region, avg, sem)';
    for cc = 5:size(barsLobe,2)
        barsLobe{6,cc} = barsLobe{6,cc}.*100;
        barsLobe{5,cc} = squeeze(nanmean(barsLobe{6,cc},2)); %mean by t
        barsLobe{4,cc} = squeeze(nanmean(barsLobe{5,cc},1)); %mean by time over pt
        for ff = 1:7
            sampSiz = size(barsLobe{6,cc},2)-sum(isnan(barsLobe{6,cc}(:,:,ff)),2);
            barsLobe{3,cc}(ff,:) = nanstd(barsLobe{6,cc}(:,:,ff)'); %Standard Deviation by time mean over pt
            barsLobe{2,cc}(ff) = nanmean(nanstd(barsLobe{6,cc}(:,:,ff)')./sqrt(sampSiz')); %Standard Error of the Mean by t mean over pt
        end
    end
    for ccc = 5:3:size(barsLobe,2)
        barsLobe{1,ccc} = barsLobe{7,ccc};
        barsLobe{1,ccc+1}(1:7,1:3) = [barsLobe{4,ccc}' barsLobe{4,ccc+1}' barsLobe{4,ccc+2}'];   % average over time, then over seizures/patients: rows = 7 bands, columns = pre-ictal / ictal / post-ictal
        barsLobe{1,ccc+2}(1:7,1:3) = [barsLobe{2,ccc}' barsLobe{2,ccc+1}' barsLobe{2,ccc+2}'];
    end

    col = size(barsLobe,1)-8;
    store2Lobe = [];
    for c = 2:3:17
        storeLobe = [{[barsLobe{1,c+3} '-preictal'];'avg-delta';'avg-theta';'avg-alpha';'avg-beta';...
            'avg-gamma';'avg-high';'avg-ultra';'std-delta';'std-theta';'std-alpha';'std-beta';...
            'std-gamma';'std-high';'std-ultra'};...
            {'';[barsLobe{1,c+3} '-ictal'];'avg-delta';'avg-theta';'avg-alpha';'avg-beta';...
            'avg-gamma';'avg-high';'avg-ultra';'std-delta';'std-theta';'std-alpha';'std-beta';...
            'std-gamma';'std-high';'std-ultra'};...
            {'';[barsLobe{1,c+3} '-postictal'];'avg-delta';'avg-theta';'avg-alpha';'avg-beta';...
            'avg-gamma';'avg-high';'avg-ultra';'std-delta';'std-theta';'std-alpha';'std-beta';...
            'std-gamma';'std-high';'std-ultra'};''];
        storeLobe = [storeLobe; cell(1,1)];
        if c == 2
            if strcmp(type,'Sz')
                storeLobe(1,2:col+1) = dataLocal(5:end,1)';
            elseif strcmp(type,'Pt')
                names = barsLobe(9:end,1);
                mask = 1;
                for r = 2:size(names,1)
                    if ~strcmpi(strtok(names(r-1,1)),strtok(names(r,1)))
                        mask = [mask; r];
                    end
                end
                names = names(mask);
                col = size(mask,1);
                storeLobe(1,2:col+1) = names';
            end
        end

        storeLobe(2:8,2:col+1) = mat2cell(barsLobe{5,c+3}',ones(7,1), ones(1,col));
        storeLobe(9:15,2:col+1) = mat2cell(barsLobe{3,c+3},ones(7,1), ones(1,col));
        storeLobe(18:24,2:col+1) = mat2cell(barsLobe{5,c+4}',ones(7,1), ones(1,col));
        storeLobe(25:31,2:col+1) = mat2cell(barsLobe{3,c+4},ones(7,1), ones(1,col));
        storeLobe(34:40,2:col+1) = mat2cell(barsLobe{5,c+5}',ones(7,1), ones(1,col));
        storeLobe(41:47,2:col+1) = mat2cell(barsLobe{3,c+5},ones(7,1), ones(1,col));

        store2Lobe{1,((c-2)./3)+1} = storeLobe;
    end
    store3Lobe = [];
    for c = 1:size(store2Lobe,2)
        store3Lobe = [store3Lobe; store2Lobe{1,c}];
    end

    % The results of every pass are kept in barConsensusLobe, one slot for each combination of Sz/Pt and
    % all / spared / impaired (slots 2-4 for Sz, 8-10 for Pt). The Excel files at the end read slots 3, 4, 9 and 10.
    % The slot does not record which settings were used, so re-running overwrites it.
    if strcmp(type,'Sz')
        if which == 1; barConsensusLobe{4,2} = store3Lobe;
        elseif which == 2; barConsensusLobe{4,3} = store3Lobe;
        elseif which == 3; barConsensusLobe{4,4} = store3Lobe;
        end
    elseif strcmp(type,'Pt')
        if which == 1; barConsensusLobe{4,8} = store3Lobe;
        elseif which == 2; barConsensusLobe{4,9} = store3Lobe;
        elseif which == 3; barConsensusLobe{4,10} = store3Lobe;
        end
    end
    save barGraphDataLobe.mat barConsensusLobe '-v7.3'
end

%% Write the Excel files
% If the six passes were run in an earlier session, barConsensusLobe is loaded from the file they saved.
if ~exist('barConsensusLobe','var')
    load barGraphDataLobe.mat
end
barConsensus = barConsensusLobe;
clearvars -except barConsensus

% [ANALYSIS-SETTING AS-2] What is written. Slots 3 / 4 are the spared / impaired seizures (one value per
% seizure) and 9 / 10 the spared / impaired patients (one value per patient). For every combination the
% script writes one block of 7 rows (delta, theta, alpha, beta, gamma, high gamma, ultra gamma) and 42 columns
% (one per seizure or patient, the rest stays empty). See README_Step5.md for the order of the blocks.
for sp = [3 9]
    imp = sp + 1;
    %% Block order: time (2 = ictal, 3 = post-ictal), then the region combination ('A' all, 'F' frontal,
    % 'E' extra-frontal, 'in' onset electrodes, 'out' outside-onset electrodes), then the cohort (impaired, spared).
    col = 1; output = [];
    textOutputIP = [];
    textOutputCN = [];
    for time = [2 3]
        for lobe = {'A' 'F' 'E' 'in' 'out'}
            for cons = [imp sp]
                barConsensus1 = barConsensus{4,cons};
                ind = 1:16:size(barConsensus1,1);
                focus = ind(time:3:size(ind,2));
                focus2 = focus(1):focus(1)+15;
                for i = 2:size(focus,2)
                    focus2 = [focus2 focus(i):focus(i)+15];
                end
                barConsensus2 = barConsensus1(focus2,:); barConsensus2(1,2:end) = barConsensus1(1,2:end);
                barConsensus3 = [];
                for i = 1:16:size(barConsensus2,1)
                    barConsensus3 = [barConsensus3; barConsensus2(i:i+7,:)];
                end
                barConsensus4 = {};
                for i = 1:size(barConsensus3,1)
                    if mod(i,8) ~= 1
                        barConsensus4(i,:) = [barConsensus3(i,1) {nanmean(cell2mat(barConsensus3(i,2:size(barConsensus3,2))))}...
                            {std(cell2mat(barConsensus3(i,2:size(barConsensus3,2))))} barConsensus3(i,2:size(barConsensus3,2))];
                    else
                        barConsensus4(i,:) = [barConsensus3(i,1) {'Average', 'Std Dev'} barConsensus3(1,2:size(barConsensus3,2))];
                    end
                end
                ind = 1:size(barConsensus4,1); ind(1:8:size(barConsensus4,1)) = [];
                barConsensus5 = cell2mat(barConsensus4(ind,4:size(barConsensus4,2)));
                for i = 1:7
                    inds = i:7:size(barConsensus5,1);
                    inds = inds([1 2 5 6]);
                    if strcmp(lobe{1},'A')
                        ipsilateral(i,1:size(barConsensus5,2)) = nanmean(barConsensus5(inds,:),1);
                    elseif strcmp(lobe{1},'F')
                        ipsilateral(i,1:size(barConsensus5,2)) = nanmean(barConsensus5(inds(1),:),1);
                    elseif strcmp(lobe{1},'E')
                        ipsilateral(i,1:size(barConsensus5,2)) = nanmean(barConsensus5(inds(2),:),1);
                    elseif strcmp(lobe{1},'in')
                        ipsilateral(i,1:size(barConsensus5,2)) = nanmean(barConsensus5(inds(3),:),1);
                    elseif strcmp(lobe{1},'out')
                        ipsilateral(i,1:size(barConsensus5,2)) = nanmean(barConsensus5(inds(4),:),1);
                    end
                end
                for i = 1:7
                    inds = i:7:size(barConsensus5,1); inds = inds(3:4);
                    if strcmp(lobe{1},'A')
                        contralateral(i,1:size(barConsensus5,2)) = nanmean(barConsensus5(inds,:),1);
                    elseif strcmp(lobe{1},'F')
                        contralateral(i,1:size(barConsensus5,2)) = nanmean(barConsensus5(inds(1),:),1);
                    elseif strcmp(lobe{1},'E')
                        contralateral(i,1:size(barConsensus5,2)) = nanmean(barConsensus5(inds(2),:),1);
                    end
                end
                output(1:7,col:col+41) = [ipsilateral nan(7,42-size(ipsilateral,2))];
                if time == 3 && mod(cons,2) == 1
                    textOutputIP = [textOutputIP {[lobe{1} '-postictal-ipsi-spa']}];
                elseif time == 3
                    textOutputIP = [textOutputIP {[lobe{1} '-postictal-ipsi-imp']}];
                elseif time == 2 && mod(cons,2) == 1
                    textOutputIP = [textOutputIP {[lobe{1} '-ictal-ipsi-spa']}];
                else
                    textOutputIP = [textOutputIP {[lobe{1} '-ictal-ipsi-imp']}];
                end

                if exist('contralateral','var')
                    if col == 1
                        output(1:7,42*20+1:42*20+42) = [contralateral nan(7,42-size(ipsilateral,2))];
                    else
                        output(1:7,end+1:end+42) = [contralateral nan(7,42-size(ipsilateral,2))];
                    end
                    if time == 3 && mod(cons,2) == 1
                        textOutputCN = [textOutputCN {[lobe{1} '-postictal-contra-spa']}];
                    elseif time == 3
                        textOutputCN = [textOutputCN {[lobe{1} '-postictal-contra-imp']}];
                    elseif time == 2 && mod(cons,2) == 1
                        textOutputCN = [textOutputCN {[lobe{1} '-ictal-contra-spa']}];
                    else
                        textOutputCN = [textOutputCN {[lobe{1} '-ictal-contra-imp']}];
                    end
                end
                col = col + 42;
                clearvars ipsilateral contralateral
            end
        end
    end
    if sp == 3
        xlswrite('fig4_BarGraphs_data.xlsx',output,'seizure','B2')
        xlswrite('fig4_BarGraphs_data_log.xlsx',log10(output/100+1),'seizure','B2')
    elseif sp == 9
        xlswrite('fig4_BarGraphs_data.xlsx',output,'patient','B2')
        xlswrite('fig4_BarGraphs_data_log.xlsx',log10(output/100+1),'patient','B2')
    end
end
