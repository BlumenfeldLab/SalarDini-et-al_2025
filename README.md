This repository contains the MATLAB code used to analyze intracranial EEG recordings for the study [“Widespread brain activity increases in frontal lobe seizures with impaired consciousness”](https://www.neurology.org/doi/10.1212/WNL.0000000000213965). The scripts quantify changes in EEG band power around seizure onset and generate the time-course and bar-graph data used to compare seizures with impaired and spared consciousness.  

# EEG seizure analysis

## 1. Input file names

| Excel workbook | Contents |
| --- | --- |
| `Test.xlsx` | The whole dataset, including impaired and spared seizures. |
| `TestImpai.xlsx` | Impaired seizures only. |
| `TestSpared.xlsx` | Spared seizures only. |
| `TestSzOnset.xlsx` | Onset time, date, region and laterality for every seizure. |

## 2. Output files

| Workbook used for final results | Use |
| --- | --- |
| `LastExit.xlsx` | Time-course data used to plot changes around seizure onset. |
| `fig4_BarGraphs_data.xlsx` | Bar-graph data used for both plotting and quantitative analysis. |

The scripts also write Excel files that we never used, including `fig3_Timecourses_data_log.xlsx` and `fig4_BarGraphs_data_log.xlsx`. We do not recommend these as final results.

## 3. Scripts

Run `quantAnalysis_noFigsWithoutBilaterals.m` for the primary band-power analysis. Its saved results feed either of the two figure scripts.

| Script | Output used |
| --- | --- |
| `Figure4Withoutbilaterals.m` | Generates the time-course data in `LastExit.xlsx`. |
| `Figure5.m` | Generates the bar-graph and quantitative-analysis data in `fig4_BarGraphs_data.xlsx`. |



<a id="step-1"></a>

## Step 1: Compile EEG seizure clips (EDF files) into one MATLAB file

This step takes a folder of short EEG recordings saved in EDF format (each one a clip cropped around a seizure) and combines them into a single MATLAB file called `data.mat`. The later analysis steps read from `data.mat` instead of opening every EDF file one by one.

> This is the first step of the analysis pipeline.

### What is in this step

| File | What it is |
|---|---|
| `EDFCompile.m` | The main script. This is the one you run. |
| `edfread.m` | A helper that reads one EDF file into MATLAB. `EDFCompile.m` calls it automatically. Written by Brett Shoelson (MathWorks); see [Credits](#step-1-credits). |

### What you need

- MATLAB (tested with MATLAB [add your version here]). No extra toolboxes are used.
- Your `.edf` files. The file extension must be lowercase (`.edf`, not `.EDF`).
- Enough memory (RAM). EDF files store numbers compactly, but MATLAB expands them, so each file takes roughly 4 times its size on disk once loaded, and more while it is being read. For example, a 240 MB EDF file needs about 1 GB or more of RAM.

### Folder layout

`edfread.m` must sit in the same folder as the `.edf` files. `EDFCompile.m` goes one level above that folder.

```
my_project/
├── EDFCompile.m          <- run this
├── data.mat              <- created by the script
└── EDFs/
    ├── edfread.m         <- must be in the same folder as the EDF files
    ├── Patient1_Sz1.edf
    ├── Patient1_Sz2.edf
    └── ...
```

The folder should contain only `.edf` files and `edfread.m`. Other files are skipped, but they can leave empty rows in `data` (see [Things to know](#step-1-things-to-know)).

### How to run it

1. Create a project folder and put `EDFCompile.m` in it.
2. Inside it, create a folder named `EDFs`. Copy all your `.edf` files **and** `edfread.m` into this folder.
3. Open `EDFCompile.m` in MATLAB and click **Run**.
4. Watch the Command Window. Each file prints `<name>.edf is being processed.` The script ends with `All Done!`.
5. `data.mat` now appears in your project folder.

If your folders are set up differently, change the two lines under **USER SETTINGS** at the top of `EDFCompile.m` (`edfFolder` and `outputFolder`).

Large files take a few minutes each. This is normal.

### What the script does

1. Looks for an existing `data.mat`. If it finds one, it loads it. If not, it starts a new, empty table with column labels.
2. Goes through every file in the `EDFs` folder.
3. Skips `edfread.m`, anything that is not a `.edf` file, and any EDF whose name is already listed in `data`.
4. Reads each new EDF file with `edfread.m` and adds one row to `data`.
5. Saves everything as `data.mat`.

### What you get: the layout of `data.mat`

`data.mat` contains one variable called `data`, a table of 5 columns (a MATLAB cell array). Row 1 holds the column labels. Each EDF file gets one row, starting at row 2.

| Column | Label | Contents |
|---|---|---|
| 1 | Filename | The EDF file name, for example `Patient1_Sz1.edf` |
| 2 | EEG Raw Data | A matrix of the signal. Each **row is a channel** and each **column is a time sample**. Values are in the units stored in the file header (see `hdr.units`, often microvolts). |
| 3 | EEG Header | A structure with information about the recording (see below) |
| 4 | EEG Start Date | When the recording started, as text in `dd.mm.yy` format (exactly as stored in the EDF file) |
| 5 | EEG Start Time | The start time, as text in `hh.mm.ss` format |

Useful fields inside the header (column 3):

| Field | Meaning |
|---|---|
| `label` | Channel names. Spaces and punctuation are removed, so `EEG Fp1` becomes `EEGFp1`. |
| `frequency` | Sampling rate of each channel, in Hz |
| `units` | Unit of each channel |
| `samples` | Number of samples per channel in each data record |
| `duration` | Length of one data record, in seconds |
| `records` | Number of data records in the file |
| `patientID`, `recordID` | Identification text stored in the EDF file (see [Privacy note](#step-1-privacy-note)) |


<a id="step-1-things-to-know"></a>

### Things to know

- **Re-running the script.** If `data.mat` already exists, the script only adds EDF files that are not in it yet. This works reliably only when the new files come *later in alphabetical order* than the files already in `data.mat`. If you are unsure, delete `data.mat` and run the script again with all your files in the folder.
- **Extra files in the `EDFs` folder.** A file that is not an EDF (for example a `.txt` file) is skipped, but it can leave an empty row in `data`. Keep the folder clean.
- **Lowercase extension.** Files ending in `.EDF` are skipped.
- **Same sampling rate for all channels.** `edfread.m` assumes every channel in a file is sampled at the same rate. A channel with a different rate is not handled correctly.
- **Memory.** All recordings are held in memory at once, so many large files may not fit on a small computer. `data.mat` is saved in MATLAB's `-v7.3` format so that files larger than 2 GB can be saved.

### Troubleshooting

| What you see | What it usually means |
|---|---|
| `Undefined function 'edfread'` | `edfread.m` is not in the `EDFs` folder. Copy it there. |
| `... was skipped` for a file you expected to be read | The extension is not lowercase `.edf`, or the file is already listed in `data.mat`. |
| `Out of memory` | Close other programs, use a computer with more RAM, or process fewer files. |
| Message about an out-of-spec value of `-1` for the number of records | The EDF header does not say how many records the file holds. `edfread.m` then tries a helper called `edfreadUntilDone`, which is not included here, so that file cannot be read. |

<a id="step-1-privacy-note"></a>

### Privacy note

EDF files can contain identifying text in their headers (patient and recording ID fields), and `data.mat` keeps the full header of every file. File names can also carry initials. Before sharing `data.mat` or the EDF files publicly, check these fields and remove or replace anything that could identify a participant.

<a id="step-1-credits"></a>

### Credits

`edfread.m` was written by Brett Shoelson, PhD (MathWorks), copyright 2009–2012 MathWorks, Inc., and is available on the MATLAB File Exchange. Please check the license on its File Exchange page and keep its header comments in place.

<a id="step-2"></a>

## Step 2: Band power around each seizure

This step takes the compiled EEG file from Step 1 (`data.mat`) together with a set of Excel sheets that describe each seizure, and calculates how EEG power in several frequency bands (delta to gamma, plus two higher bands) changes around seizure onset. Power is measured in 1-second bins and compared with a baseline recorded before the seizure. The result is sorted by brain region and averaged across electrodes, seizures or patients. Later steps use these results to make the time-course and bar-graph figures.

> This is the second step of the analysis pipeline. It needs the `data.mat` file made in [Step 1](#step-1).

**Important:** this script was written for one specific dataset. Several parts (Excel layout, number of seizures, which seizures belong to which group, the list of brain regions) are built around that dataset and must be changed before you can use your own data. These parts are marked in the code with the tags `[DATASET-SPECIFIC DS-n]` and listed in [What you must change for your own data](#step-2-what-you-must-change-for-your-own-data).

### What is in this step

| File | What it is |
|---|---|
| `quantAnalysis_noFigsWithoutBilaterals.m` | The main script. This is the one you run. |
| `Test.xlsx`, `TestSpared.xlsx`, `TestImpai.xlsx` | Excel workbooks that describe every seizure: times, onset side, electrode groups and artifacts. They are the same layout, for all seizures, the "spared" seizures and the "impaired" seizures. The workbooks are included in this archive. For a new dataset, prepare workbooks with the layout described in [The Excel files](#step-2-the-excel-files). |
| `TestSzOnset.xlsx` | Excel sheet with the frontal-lobe onset region of every seizure. Also made by you. |

### What you need

- MATLAB [add your version here]. The script uses `xlsread`, `nanmean` and `nanstd`, so the Statistics and Machine Learning Toolbox is needed [please confirm]. The Signal Processing Toolbox is only needed if you set both `removeArtft = false` and `ft = false` (see [Analysis settings](#step-2-analysis-settings-you-can-change)).
- `data.mat` from Step 1 in the same folder. It is only read when `complete = false` (see [Things to know](#step-2-things-to-know)).
- The four Excel files above, in the layout described below, in the same folder. You need the workbook for the group you run (`which`, see below) plus `TestSzOnset.xlsx`, which is always read. To run all three groups you need all four.
- Time and memory. The power calculation runs an FFT for every electrode and every second of every recording, and holds all recordings in memory at once. Expect it to be slow (the script prints its progress). It only has to be done once, because the results are saved (see [Things to know](#step-2-things-to-know)). In the original dataset (51 seizures) `data.mat` is about 30 GB once loaded, so the computer needs at least that much free memory. This applies only to a first run or a recalculation: with `complete = true` the script does not load `data.mat` at all. The saved results are much smaller (about 0.4 GB for all 51 seizures).

### Folder layout

Everything is read from, and saved to, the MATLAB **current folder**. The script does not set any folder itself.

```
my_project/
├── EDFCompile.m                               <- Step 1
├── quantAnalysis_noFigsWithoutBilaterals.m    <- run this (Step 2)
├── data.mat                                   <- made by Step 1
├── Test.xlsx                                  <- you provide
├── TestSpared.xlsx                            <- you provide
├── TestImpai.xlsx                             <- you provide
├── TestSzOnset.xlsx                           <- you provide
├── dataPower.mat                              <- created by this script (all seizures)
├── dataPowerSpa.mat                           <- created by this script (spared)
├── dataPowerImp.mat                           <- created by this script (impaired)
├── barGraphData.mat                           <- created by this script
└── EDFs/
    └── ...
```

Make sure MATLAB's current folder is `my_project` before you run the script.

<a id="step-2-what-you-must-change-for-your-own-data"></a>

### What you must change for your own data

Search the script for the tag (for example `DS-4`) to find each place. Line numbers refer to `quantAnalysis_noFigsWithoutBilaterals.m` as provided here.

| ID | What is specific to the original dataset | Where (line) | What to do |
|---|---|---|---|
| **DS-1** | **Excel file names and sheet numbers.** `Test.xlsx`, `TestSpared.xlsx`, `TestImpai.xlsx` and `TestSzOnset.xlsx` are typed into the code. Sheets 1, 2 and 4 are read by number. No folder is set, so everything must be in the current folder. | 75, 121 | Keep these names, or edit the `xlsread(...)` calls (lines 126-142 and 154-158 for the three group workbooks; lines 649, 673 and 1057 for `TestSzOnset.xlsx`). Keep the sheets in the same order. |
| **DS-2** | **Excel column layout.** The script reads columns by number (see the tables in [The Excel files](#step-2-the-excel-files)). Data starts in row 3 of sheets 1 and 4, and in row 2 of sheet 2 and of `TestSzOnset.xlsx`. EDF file names in column 2 must match `data.mat` exactly. Sheet 4 is matched to `data` by **position**, not by file name. | 121, 160, 185, 198, 218, 224, 644, 671, 1371 | Build your workbooks in the same layout, or change the column numbers in the code. |
| **DS-3** | **Number of seizures.** The cohort size is typed into the code: 51 seizures (all), 24 (spared), 27 (impaired), 52 rows in `data`, and values such as `54`, `55`, `28`, `31`, `3:53`, `3:26`, `3:29`. `data` is also expected to have 15 columns after the first run. | 132, 144, 224, 644, 691, 771, 1039 | Replace each count with your own (for example, 51 becomes the number of seizures you have). Search for the numbers `51`, `52`, `54`, `55`, `53`, `26`, `29`, `28`, `31`. |
| **DS-4** | **Which seizures belong to which group.** `which = 1/2/3` selects all, spared or impaired seizures. The spared and impaired groups are chosen by **row numbers** in `data` (two typed lists), and the table `combo` records, for each seizure, its group (1 = impaired, 2 = spared) and its patient number. | 57, 132, 144, 771, 1371 | Replace the two row lists and the `combo` table with ones for your cohort. `combo` must have one row per seizure, in the same order as the rows of `data`; seizures of the same patient must be next to each other and the patient number must increase. If you have no groups, use only `which = 1` and make every row of `combo` the same group. |
| **DS-5** | **Brain-region scheme.** 16 regions, right side then left side: medial, lateral and orbital frontal; lateral and medial temporal; lateral and medial parietal; occipital. The same order is used in the Excel columns H-W of sheet 1, in the table labels, in `labels = {'IMF','ILF', ...}`, and in a few typed layout numbers (`main(4,:)`, 16 and 48 in loops, and the 768-row `barConsensus` layout). | 172, 218, 959, 1013, 1352 | If you use a different set of regions, change the region names and the number 16 (and 48 = 16 x 3 epochs) everywhere they appear. |
| **DS-6** | **Onset side coding.** Onset side is `L` or `R`. Left-onset seizures have their right and left halves swapped, so regions read "ipsilateral" then "contralateral". | 616 | Use `L`/`R` in column G of sheet 1, or change the comparison in the code. For data without a side, comment out the swap. |
| **DS-7** | **Date and time formats.** The EDF header date is read as `dd.mm.yy` and assumed to be in the 2000s (`'20'` is added to the year). The Excel dates must reach MATLAB as text that `datenum` can read (an Excel serial number would be accepted but give a wrong date), and the times as a fraction of a day (this is how `xlsread` returned them on the original setup [please confirm for your setup]). | 231 | Check that the seizure start time computed for one seizure matches your EEG. If your EDF header uses another format, change the date parsing. |
| **DS-8** | **Sampling rate.** Taken from the first channel; all channels are assumed to have the same rate. | 207 | Nothing to change, but check your sampling rate against the bands (see AS-3). |

<a id="step-2-analysis-settings-you-can-change"></a>

#### Analysis settings you can change

These are choices made for the original analysis. They are not tied to the dataset, so keep them for a like-for-like analysis, or change them on purpose.

| ID | Setting | Default | Notes |
|---|---|---|---|
| **AS-1** | Run switches: `complete`, `removeArtft`, `which`, `type`, `errBars`, `focus`, `vali` | `complete = true`, `removeArtft = true`, `which = 1`, `type = 'Sz'` | `complete = true` skips the slow power calculation and loads the saved `dataPower*.mat` file. **Set `complete = false` the first time** and whenever your data or settings change. `type = 'Sz'` averages across seizures, `'Pt'` averages within each patient first. `focus = true` keeps 1-second resolution in the time-course arrays, `false` averages 10-second bins. `errBars` and `vali` are not used in this script; they are kept for the later scripts. |
| **AS-2** | Time windows (`dt`, `tneg`, `tpos`) | 1 s bins, 30 s baseline, 180 s after onset | The numbers 30, 180 and 65 are also typed into many other lines (see AS-6), so changing `tneg`/`tpos` alone will give wrong results. |
| **AS-3** | Frequency bands (Hz) | delta 0.5-4, theta 4-8, alpha 8-13, beta 13-25, gamma 25-50, high gamma 50-58 and 62-115, ultra gamma 50-75 | The 3rd dimension of the power arrays is these 7 bands, in this order. A band whose lower edge is above half the sampling rate comes out as NaN; a band that only partly exceeds it is calculated from the frequencies that exist. The 62-115 Hz gap applies to the FFT path only (`bandpower` uses 50-115 Hz). |
| **AS-4** | How power is calculated | FFT of each 1-second bin, no window, `ft = true` | The value for each band is the mean of the single-sided FFT amplitude spectrum inside the band (the script calls this "power"). With `removeArtft = false` and `ft = false`, MATLAB's `bandpower` is used instead. |
| **AS-5** | How change from baseline is expressed | `analysis = 'FC+lin'` | The baseline is the mean of the bins in the `tneg` seconds before onset, per electrode and band. `FC+lin` = (power - baseline) / baseline. `F+lin` = power / baseline. The `log` options apply log10 to the same ratio. |
| **AS-6** | Hard-coded epoch lengths and array widths | 30, 180, 65, 211, 216, 280, and 10-second bins | See the comments at lines 914, 983 and 1254. |

#### A short checklist for new data

1. Prepare the workbooks in the [layout below](#step-2-the-excel-files) (or change the column numbers in the code, DS-2).
2. Run Step 1 so `data.mat` contains your EDF files. The rows of `data` are in alphabetical order of file name.
3. Replace the typed row lists and the `combo` table (DS-4) and the typed seizure counts (DS-3).
4. Check the region scheme (DS-5) and the onset-side coding (DS-6).
5. Set `complete = false` (AS-1) and run on a few seizures first (see the tip at line 166 of the script) to check that start times and electrode indices look right.

<a id="step-2-the-excel-files"></a>

### The Excel files

All workbooks are read with `xlsread`. Examples below are made up.

#### `Test.xlsx`, `TestSpared.xlsx`, `TestImpai.xlsx`

Same layout in all three. `Test.xlsx` lists all seizures. `TestSpared.xlsx` and `TestImpai.xlsx` list only the seizures of that group, in the same order as in `Test.xlsx`. Each workbook has four sheets:

| Sheet | Name in the original | Read by the script? |
|---|---|---|
| 1 | General info | Yes: seizure times, onset side and electrode groups |
| 2 | Artifact | Yes: segments to leave out (only if `removeArtft = true`) |
| 3 | Electrode Location | No. A reference sheet that records how electrode names (for example `L3-6`) were converted into row numbers of the EEG matrix. |
| 4 | FrontElectrodDivisionBasedOnSz | Yes: frontal electrodes involved or not involved in the onset |

**Sheet 1 (General info).** Rows 1-2 are headers. One row per seizure, from row 3.

| Column | Header | Example | Meaning |
|---|---|---|---|
| A | Patient Name | `Patient1` | Saved with the results (see [Privacy note](#step-2-privacy-note)). For `type = 'Pt'`, the **first word** of the name must be the same for all seizures of one patient and different from the next patient's: patients are counted from it, and the count must match `combo`. |
| B | EDF Filename | `Patient1_Sz1.edf` | Must be **exactly** the file name stored in `data.mat`. |
| C | Sz Start Date | `1/15/2020` | Seizure start date |
| D | Sz Start Time | `13:31:20` | Seizure start time (24 h) |
| E | Sz End Date | `1/15/2020` | Seizure end date |
| F | Sz End Time | `13:32:20` | Seizure end time (24 h) |
| G | Onset Side (R/L) | `L` | `L` or `R` |
| H-W | 16 regions, right side first (H-O), then left side (P-W) | `[1:3 7:10]` | Electrodes in that region, written as a MATLAB vector. `[]` if none. |
| X | Note | | Not used. |

The 16 region columns are, in order: medial frontal, lateral frontal, orbital frontal, lateral temporal, medial temporal, lateral parietal, medial parietal, occipital, repeated for the left side. The numbers are **row numbers of the EEG matrix** in `data{n,2}`, that is, the channel order inside the EDF file. For example, `[1:5,9:10,15]` means channels 1 to 5, 9 to 10 and 15.

**Sheet 2 (Artifact).** Row 1 is the header. One row per artifact (a seizure with several artifacts has several rows).

| Column | Header | Example | Used? |
|---|---|---|---|
| B | EDF Filename | `Patient1_Sz1.edf` | Yes. Repeat on every row. |
| H | Artifact Start Time | `13:30:57` | Yes. Time of day, on the seizure's start date. |
| I | Artifact End Time | `13:30:58` | Yes |
| J | Electrode Index (row on EEG, `:` = all) | `3` or `:` | Yes. A channel number, or `:` for all channels. |
| K | Freq Exclusions (5-gamma, 4-beta, 3-alpha, 2-theta, 1-delta) | `:` or `5` | Yes. `:` for all bands, or a band number. |
| A, C-G | Patient name, seizure information, artifact electrode name | | Not used by the code. They help the person reviewing the file. |

Within each seizure, list the all-electrode (`:`) rows first, in time order, followed by the single-electrode rows (the script sorts those itself).

**Sheet 4 (FrontElectrodDivisionBasedOnSz).** Rows 1-2 are headers. One row per seizure, from row 3. **The rows must be in the same order as the rows of `data`**, because this sheet is matched by position, not by file name.

| Column | Header | Example | Used? |
|---|---|---|---|
| A-G | Same as sheet 1 | | Not used by the code (kept so you can check the row order). |
| N | Frontal Electrodes that were involved in the seizure onset | `[6:8 51:52]` | Yes. MATLAB vector. |
| O | Frontal Electrodes that were not involved in the seizure onset | `[1:5 9:20]` | Yes. MATLAB vector. |
| H-M | Other grouping columns | | Not used by the code. |
| P-Q | (leave empty) | | The script writes its results into these two columns in memory, so anything typed there is overwritten. |

Anything below the last seizure row is read but ignored: the script only uses rows 3 to 53 for all seizures, 3 to 26 for spared and 3 to 29 for impaired (DS-3).

#### `TestSzOnset.xlsx`

One sheet, row 1 is the header, one row per seizure.

| Column | Header | Example | Meaning |
|---|---|---|---|
| B | EDF Filename | `Patient1_Sz1.edf` | Matched to `data` by file name in one place and by position in another, so keep the same order as `Test.xlsx`. |
| H | Onset Region | `LF OF` | Text containing `MF` (medial frontal), `LF` (lateral frontal) and/or `OF` (orbital frontal). |
| A, C-G, I | Patient name, seizure information, note | | Not used by the code. |

### How to run it

1. Finish Step 1, so `data.mat` is in your project folder.
2. Put the Excel files in the same folder and make the changes in [What you must change for your own data](#step-2-what-you-must-change-for-your-own-data).
3. In MATLAB, set the current folder to your project folder.
4. Open `quantAnalysis_noFigsWithoutBilaterals.m`. In the settings near the top, set `complete = false` for the first run, and choose `which` (1 all, 2 spared, 3 impaired) and `type` (`'Sz'` or `'Pt'`).
5. Click **Run**. Progress is printed in the Command Window, one line per file and per electrode.
6. When it finishes, the file `dataPower.mat` (or `dataPowerSpa.mat` / `dataPowerImp.mat`) appears in your folder.
7. Each `which` (all, spared, impaired) saves its own `dataPower*.mat` file, so run the script once with `complete = false` for every `which` you need. After that, set `complete = true` to switch between them and between `type = 'Sz'` and `'Pt'` without repeating the slow calculation.

### What the script does

1. Reads the settings, loads `data.mat` (or uses `data` or `dataStore` if they are already in the workspace) and adds the extra columns to `data`.
2. Reads the Excel sheets for the chosen group, and the list of artifacts if `removeArtft = true`.
3. For each seizure: finds its row in the Excel sheet by file name, works out the seizure start and end sample from the EEG start time and the seizure times, and cuts the whole recording into 1-second bins that line up with seizure onset.
4. For every electrode and every bin, runs an FFT and takes the mean value in each frequency band. Bins that overlap an artifact are set to NaN.
5. Calculates the change from baseline (see AS-5), then sorts the result into the 16 brain regions using the electrode lists from the Excel sheet.
6. Saves the results as `dataPower*.mat` (skipped if `complete = true`, which loads them instead).
7. Swaps right/left to ipsilateral/contralateral for left-onset seizures, averages across electrodes, then across seizures (`'Sz'`) or patients (`'Pt'`), and calculates the standard error of the mean.
8. Splits frontal electrodes into "involved in onset" and "not involved in onset", aligns the data to seizure onset and offset, and builds the arrays used for the time-course and bar-graph figures. The bar-graph results are saved in `barGraphData.mat`.

### What you get

| File or variable | Contents |
|---|---|
| `dataPower.mat`, `dataPowerSpa.mat`, `dataPowerImp.mat` | Seven variables, saved right after the power calculation, with a header row 1 and one row per seizure from row 2: `dataElec` (electrode lists by region), `dataElecHal` (the whole of sheet 4 of the workbook, with the change from baseline of the frontal onset and non-onset electrodes added in columns 16 and 17), `dataLocal` (change from baseline by region), `eegHistBase`, `eegHistSz` (baseline and seizure values by region), `eegFCend` (the full change-from-baseline data of each seizure and the bin numbers of baseline start, onset, offset and 180 s after onset), and `indexes` (the same four time points, in seconds from the start of the recording; row 1 is a placeholder, `[-1 0 1 2]`). |
| `barGraphData.mat` | One variable, `barConsensus`, a 4 x 13 cell. Rows 1-3 are headers (`Sz`/`Pt`, group `All`/`Spa`/`Imp`, resolution `1sec`/`10sec`) and row 4 holds the data. Column 1 holds the row labels, and columns 2-13 are twelve slots: columns 2-7 are `Sz` (2-4 at 1 s for All/Spa/Imp, 5-7 at 10 s) and columns 8-13 are `Pt` (8-10 at 1 s, 11-13 at 10 s). Each slot is filled only when you run that combination. See [Layout of a `barConsensus` slot](#step-2-layout-of-a-barconsensus-slot). |
| Workspace variables | Many variables used by the later scripts, for example `dataLocal`, `dataEnd`, `dataEndTC`, `onOffGraphData`, `onOffDataEnd`, `spaSz`, `spaSzTC`, `bars`. Do not `clear` the workspace between this script and the next one. |

After the script has finished (in the workspace, not in the saved files), `dataLocal`, `eegHistBase` and `eegHistSz` have three extra rows on top: row 1 is the average, row 2 the standard error of the mean, row 3 the individual values, row 4 the region labels, and rows 5 onward one row per seizure. Columns 3-18 are the 16 regions. Averages in `dataLocal` are in percent.

**Example from the original dataset** (to help you check your own run):

| Item | Size in the original run | What it means |
|---|---|---|
| `dataLocal`, `dataElec`, `eegHistBase`, `eegHistSz` in `dataPower.mat` | 52 x 18 | 1 header row + 51 seizures; 2 label columns + 16 regions. `dataPowerSpa.mat` has 25 rows (24 spared seizures) and `dataPowerImp.mat` has 28 rows (27 impaired seizures). |
| `dataLocal{2,3}` (first seizure, first region) | 0 x 210 x 7 | electrodes x time bins x bands. This region has no electrodes in that seizure, so 0 rows. 210 bins = 30 s baseline + 180 s after onset. |
| `eegFCend{2,2}` (first seizure) | 256 x 485 x 7 | channels x 1-second bins of the whole recording x bands |
| `eegFCend{2,3}` (first seizure) | 165 195 253 374 | bin numbers of baseline start, onset, offset and the end of the kept window. Baseline is 30 bins (165 to 194); the kept window after onset is 180 bins (195 to 374). |
| `indexes` | 52 x 4 | placeholder row + one row per seizure |
| `barConsensus` | 4 x 13 | 12 result slots (Sz/Pt x all/spared/impaired x 1 s/10 s) + a label column |
| `barConsensus{4,k}` (one slot) | 768 x 52 (`Sz`, all), 768 x 25 (`Sz`, spared), 768 x 28 (`Sz`, impaired); 768 x 25, 12 and 17 for `Pt` | 768 rows = 16 regions x 48 rows. Columns = 1 label column + one per seizure (51, 24, 27) or per patient (24, 11, 16). |

<a id="step-2-layout-of-a-barconsensus-slot"></a>

#### Layout of a `barConsensus` slot

Each slot is a cell array with 48 rows for every one of the 16 regions (ipsilateral to the onset first: `IMF`, `ILF`, ... `IO`, then the contralateral `CMF`, ... `CO`), one after the other:

| Rows within a region block | Contents |
|---|---|
| 1 | Label `<region>-preictal`, then (columns 2 onward) the seizure or patient names, in the first region block only |
| 2-8 | `avg-delta`, `avg-theta`, `avg-alpha`, `avg-beta`, `avg-gamma`, `avg-high`, `avg-ultra`: average over the baseline time bins, one value per seizure or patient, in percent |
| 9-15 | `std-` rows: standard deviation over the same time bins |
| 17-31 | The same for the seizure (`-ictal`), label in row 17, averages in rows 18-24, standard deviations in rows 25-31 |
| 33-47 | The same for the post-ictal period (`-postictal`), label in row 33 |
| 16, 32, 48 | Blank separator rows |

Nothing in the slot records which `analysis` or `removeArtft` setting produced it (see [Things to know](#step-2-things-to-know)).

<a id="step-2-things-to-know"></a>

### Things to know

- **The first run needs `complete = false`.** With `complete = true` the script looks for `dataPower*.mat`, which does not exist yet.
- **Changing the data means recalculating.** If you add or remove EDF files, change an Excel sheet, or change a setting, set `complete = false` again.
- **Row order matters.** The spared and impaired groups, `combo` and sheet 4 all depend on the order of the rows in `data`. If you re-run Step 1 with different files, re-check them.
- **Artifacts that apply to all electrodes need a single-electrode partner.** If every artifact row of a seizure on sheet 2 is `:` (all electrodes), the code sets `notAll` and `notAllSave` to `false` and those rows are never applied. Seizures that have at least one single-electrode row are handled. Add such a row, or change the code, if this applies to you.
- **Artifact times** are added to the seizure start date, so an artifact logged after midnight on a seizure that started before midnight is placed on the wrong day.
- **Bands 6 and 7 and artifact exclusions.** The lines that calculate high gamma and ultra gamma test the gamma flag (`gFreq`) instead of their own, so excluding only band 6 or 7 for an artifact has no effect, and excluding band 5 also skips bands 6 and 7 for that bin (as far as the code shows, they stay at 0, not NaN). Bands 1-5 are not affected.
- **Only the first five bands** are summarised in rows 1-2 (average and SEM) of `eegHistBase`, `eegHistSz` and `spaSz`. Row 3 and `barConsensus` cover all seven.
- **Bin edges.** Bins are built backwards and forwards from seizure onset, so onset is always a bin boundary. A seizure with less than 30 s of recording before onset has a shorter baseline.
- **`barGraphData.mat` accumulates.** Each run fills only its own slot (type x group x resolution) and leaves the others alone. The slot does not record the `analysis` or `removeArtft` setting, so running again with a different setting silently overwrites it. Delete the file to start from empty slots.
- **The 1 s and 10 s slots may hold the same numbers.** In the code, the bar-graph values are calculated from the 1-second data and do not depend on `focus`, so the `1sec` and `10sec` slots should be identical [please confirm: `b = load('barGraphData.mat'); c = b.barConsensus; isequaln(c{4,2}, c{4,5})`].
- **Warnings are switched off** at the start of the script (`warning('off','all')`).
- **`data.mat` is not changed.** The extra columns added to `data` exist only in memory (and in `dataStore`); the saved `data.mat` keeps the 5 columns from Step 1.

### Troubleshooting

| What you see | What it usually means |
|---|---|
| `not finding excel row` | A file name in `data.mat` is not in column 2 of sheet 1 of the workbook, or is spelled differently. |
| An error that an Excel file cannot be opened or found | The workbook is not in MATLAB's current folder, or its name differs from the one in the code (DS-1). |
| `Index exceeds matrix dimensions` or `Subscript indices must either be real positive integers...` right after reading the sheets | An electrode number is larger than the number of channels in that EDF, or `data` and the workbook have different numbers of rows (DS-3, DS-4). Check the electrode lists and the typed counts. |
| Results look shifted in time | The seizure date or time in Excel does not match the EEG start time (DS-7). |
| Time-course figures look wrong after changing `tneg` or `tpos` | The typed values 30, 180 and 65 were not changed everywhere (AS-6). |
| Everything is NaN for one band | The band's lower edge is above half the sampling rate (AS-3). |
| `Undefined function 'nanmean'` | The Statistics and Machine Learning Toolbox is not installed. |

<a id="step-2-privacy-note"></a>

### Privacy note

The Excel files contain patient names, EDF file names, and seizure dates and times. The saved results are not anonymous either: `dataPower*.mat` stores the patient name (in `eegFCend`) and the EDF file name (in `dataElec` and the other tables), and `barGraphData.mat` stores EDF file names (`Sz` slots) or patient names (`Pt` slots) in the first row of every slot. **Do not upload the Excel files, `data.mat`, any `dataPower*.mat` file or `barGraphData.mat` to a public repository.** Share only the code, and, if you want to show the format, a workbook with made-up names, file names and dates. Dates and times of events can be identifying, so check your institution's rules before sharing real ones.

### Credits

Step 2 script: [add author and citation here]. `edfread.m`, used in Step 1, was written by Brett Shoelson (MathWorks); see the [Step 1](#step-1-credits).

<a id="step-3"></a>

## Step 3: Time-course data for the figures

This step turns the band-power results of [Step 2](#step-2) into the numbers behind the time-course figure. It regroups the 16 brain regions into four larger groups (ipsilateral and contralateral, frontal and extra-frontal), adds two groups of frontal electrodes defined by the seizure onset, and averages each group over seizures (or over patients) in 10-second bins, from 30 s before to 180 s after seizure onset. It does this separately for the **spared** and the **impaired** seizures and writes the result to Excel. The file `LastExit.xlsx` is then imported into GraphPad Prism to draw the figure.

> This is the third step of the analysis pipeline. It needs the files `dataPowerSpa.mat` and `dataPowerImp.mat` made in [Step 2](#step-2). It does not read any EEG and it does not read any Excel workbook.

**Important:** like Step 2, this script was written for one specific dataset. Several parts (the two cohorts, the typed number of seizures, the table that assigns seizures to patients, the way patients are told apart by their names, the region scheme) are built around that dataset and must be changed before you can use your own data. They are marked in the code with the tags `[DATASET-SPECIFIC DS-n]` and listed in [What you must change for your own data](#step-3-what-you-must-change-for-your-own-data). The numbers DS-n and AS-n in this README are **not** the same as in the Step 2.

### What is in this step

| File | What it is |
|---|---|
| `Figure4Withoutbilaterals.m` | The script. This is the one you run. |
| `script_changes.html` | A colour-coded view of what was added and removed compared with the working copy of the script. Optional reading. |

### What you need

- MATLAB [add your version here]. The script uses `nanmean`, `nanstd` and `xlswrite`. `nanmean` and `nanstd` need the Statistics and Machine Learning Toolbox [please confirm]. `xlswrite` works best on Windows with Excel installed; without Excel it has limitations [please confirm for your setup]. In recent MATLAB releases `writematrix` is the recommended replacement.
- **The results of Step 2 for both cohorts:** `dataPowerSpa.mat` (Step 2 run with `which = 2`) and `dataPowerImp.mat` (run with `which = 3`). Each is made by running Step 2 once with `complete = false`. See [How to run it](#step-3-how-to-run-it).
- `barGraphData.mat` from Step 2 is optional. If it does not exist, this script creates an empty one (see [Things to know](#step-3-things-to-know)).
- Memory and time. The Step 2 results are much smaller than `data.mat` (about 0.4 GB for all 51 seizures in the original dataset), so an ordinary computer is enough. [add a typical run time here]

### Folder layout

Everything is read from, and saved to, the MATLAB **current folder**. The script does not set any folder itself.

```
my_project/
├── quantAnalysis_noFigsWithoutBilaterals.m    <- Step 2
├── Figure4Withoutbilaterals.m                 <- run this (Step 3)
├── dataPowerSpa.mat                           <- made by Step 2 (which = 2)
├── dataPowerImp.mat                           <- made by Step 2 (which = 3)
├── barGraphData.mat                           <- made by Step 2 (optional)
├── LastExit.xlsx                              <- created by this script
├── fig3_Timecourses_data.xlsx                 <- created by this script
└── fig3_Timecourses_data_log.xlsx             <- created by this script
```

Make sure MATLAB's current folder is `my_project` before you run the script.

<a id="step-3-what-you-must-change-for-your-own-data"></a>

### What you must change for your own data

Search the script for the tag (for example `DS-4`) to find each place. Line numbers refer to `Figure4Withoutbilaterals.m` as provided here.

| ID | What is specific to the original dataset | Where (line) | What to do |
|---|---|---|---|
| **DS-1** | **The two cohorts and the four passes.** The script runs four passes: spared seizures, impaired seizures, spared patients, impaired patients. `which = 2` means spared and `which = 3` means impaired; these are the two groups of the original study. | 51-65 | If your groups differ, change the loop (`for a = 1:4`) and the two `which` values. With one group only, loop over one `which`. |
| **DS-2** | **Names of the Step 2 results.** `dataPowerSpa.mat` and `dataPowerImp.mat` are typed into the code. | 81-90 | Keep these names, or edit the `load` lines. They must be in the current folder. |
| **DS-3** | **Number of seizures.** The size of each cohort is typed into the code: 24 spared seizures (rows `3:26` of the sheet-4 table `dataElecHal`; rows `5:28` of the other tables), 27 impaired seizures (`3:29`, `5:31`), 51 seizures in total. | 131-139, 202-206, 407-413 | Replace each count with your own: `3:26` and `3:29` are 2 + the number of seizures, `28` and `31` are 4 + the number of seizures. |
| **DS-4** | **Which seizure belongs to which patient and group.** The table `combo` has one row per seizure of the full cohort, in the same order as the rows of `data` from Step 1. Column 1 is the group (1 = impaired, 2 = spared), column 2 the patient number. It is used only for `type = 'Pt'`. | 199-203 | Replace it with a table for your cohort (same rules as in Step 2: one row per seizure, seizures of one patient next to each other, patient numbers increasing). It must give the same patients as DS-5. |
| **DS-5** | **How patients are told apart in this script.** Seizures are assigned to patients by the **first four characters of the patient name** (column A of the Excel sheet): consecutive rows with the same first four characters are one patient. The same rule is used a second time further down. | 730-738, 906-912 | Make sure that (a) every patient name is at least 4 characters long (otherwise MATLAB reports an index error), (b) two different patients never start with the same four characters, and (c) the seizures of one patient are on consecutive rows. For example `Pt01`, `Pt02` ... works; `Patient1`, `Patient2` ... does **not**, because every name starts with `Pati` and all patients would be merged into one. Otherwise change the `(1:4)` in the two `strcmp` lines. |
| **DS-6** | **Brain-region scheme.** 16 regions, ipsilateral first (medial, lateral and orbital frontal; lateral and medial temporal; lateral and medial parietal; occipital), then the same 8 contralateral. The group definitions (which regions form IF, IEF, CF and CEF) are column numbers of the table `onOffGraphData` (region *k* is in column `7 + 3*(k-1)`). | 333, 380-384, 419, 576, 604, 625, 755-762 | If you use another set of regions, change the labels, the lists in `inds` (see AS-5) and the typed numbers 16, 48 (= 16 x 3) and 52/54 in those lines. |
| **DS-7** | **Onset side coding.** The onset side is `L` or `R`. For left-onset seizures the right and left halves are swapped, so that regions read "ipsilateral" then "contralateral". | 99-125, 416-420 | Use `L`/`R` in the Excel sheet that fed Step 2, or change the comparisons in the code. |

#### Analysis settings you can change

These are choices made for the original analysis. They are not tied to the dataset. Keep them for a like-for-like analysis, or change them on purpose.

| ID | Setting | Default | Notes |
|---|---|---|---|
| **AS-1** | `analysis`, `focus`, `type` | `analysis = 'FC+lin'`, `focus = false`, `type` set by the loop | `analysis` must be the setting that was used in Step 2: the log transform at the end, `log10(x/100 + 1)`, is only correct for the fractional change `'FC+lin'` (power minus baseline, divided by baseline). `focus = false` gives 10-second bins (21 time points); keep it, because the ranges in AS-4 assume 21 bins. `complete`, `removeArtft`, `errBars` and `vali` are set at the top but are **not used** in this script. |
| **AS-2** | Time windows (`dt`, `tneg`, `tpos`) | 1 s bins, 30 s baseline, 180 s after onset | Must be the same as in Step 2. The numbers 30, 180, 65 and 210 are also typed into other lines (AS-3), so changing `tneg` or `tpos` alone gives wrong results. |
| **AS-3** | Hard-coded window lengths | 30, 180, 65, 210 | 180 at lines 366-367 and 498-499; 65 at lines 372-373 and 462-463 (5 s from the end of the seizure plus 60 s after it); 210 (= 30 + 180) at lines 828, 841 and 847; 21 (= 210 / 10) in AS-4. |
| **AS-4** | Layout of `dataEndTC` and the rows and columns that are kept | rows 46:75, columns 1:21 | `dataEndTC` is built from blocks of 15 rows (7 band averages, 7 band SEMs, 1 empty row) in the order given by the list `[3:7 0 8:9 0]` (line 515). Rows 46:75 are the Onset and Outside-onset blocks and are the only ones used (line 941). Do not reorder the list and do not change `focus`. |
| **AS-5** | How regions are grouped | IF = regions 1-3, IEF = 4-8, CF = 9-11, CEF = 12-16 | Lines 755-762, the lists `inds`. IF = ipsilateral frontal, IEF = ipsilateral extra-frontal, CF = contralateral frontal, CEF = contralateral extra-frontal. |
| **AS-6** | What is written, and how | See [What you get](#step-3-what-you-get) | Lines 951-960. Percent change from baseline in the `fig3_` files; `log10(power / baseline)` in the `_log` file and in `LastExit.xlsx`. |

#### A short checklist for new data

1. Run Step 2 for both cohorts with `complete = false`, so that `dataPowerSpa.mat` and `dataPowerImp.mat` exist (and with the same `analysis`, `tneg` and `tpos` that you set here).
2. Replace the typed counts (DS-3) and the `combo` table (DS-4).
3. Check the patient names (DS-5) and the region scheme (DS-6).
4. Run in a clean MATLAB session.
5. Compare the sample sizes in `fig3_Timecourses_data.xlsx` (sheet `N+SzTime`) with the number of seizures and patients you expect.

<a id="step-3-how-to-run-it"></a>

### How to run it

1. Finish Step 2 for both cohorts. In the Step 2 script, set `complete = false` and `which = 2`, run it, then set `which = 3` and run it again. Each run saves its own file (`dataPowerSpa.mat`, `dataPowerImp.mat`) and the `type` you used does not matter for these files.
2. Make the changes in [What you must change for your own data](#step-3-what-you-must-change-for-your-own-data).
3. Start a **clean MATLAB session** (type `clear all`), because the script keeps variables from one pass to the next. Set the current folder to your project folder.
4. Open `Figure4Withoutbilaterals.m` and click **Run**. There is no setting to choose: the four passes run one after another and print their progress in the Command Window (the patient passes print lines such as `dataLocal - 3/16`).
5. When it finishes, `LastExit.xlsx`, `fig3_Timecourses_data.xlsx` and `fig3_Timecourses_data_log.xlsx` are in your folder. Import `LastExit.xlsx` into GraphPad Prism (see [Using LastExit.xlsx in GraphPad Prism](#step-3-using-lastexitxlsx-in-graphpad-prism)).

### What the script does

For each of the four passes (spared/seizures, impaired/seizures, spared/patients, impaired/patients):

1. Loads the Step 2 results of the cohort (`dataPowerSpa.mat` or `dataPowerImp.mat`) and adds three summary rows on top of the tables (average, SEM, all values).
2. For left-onset seizures, swaps the right and left halves so that the 16 regions read ipsilateral first, then contralateral (DS-7).
3. Takes the change from baseline of the frontal electrodes that were **involved** in the seizure onset ("Onset") and of those that were **not involved** ("Outside onset"). These come from sheet 4 of the Step 2 workbook and are stored in columns 16 and 17 of `dataElecHal`. Each seizure is averaged over its electrodes.
4. Pools the electrodes of the regions in each lobe group (IF, IEF, CF, CEF, see AS-5) and averages them for every seizure. For `type = 'Pt'`, the seizures of one patient are then averaged into one value per patient (DS-4, DS-5).
5. Multiplies by 100 (percent change), then calculates for every group, band and time point the average over seizures (or patients) and the standard error of the mean, ignoring missing values (NaN).
6. Averages the 1-second values into 21 ten-second bins: three bins for the 30 s before onset and eighteen bins for the 180 s after onset.
7. Counts how many seizures (or patients) contribute to each group and calculates the average seizure duration.
8. Updates the bar-graph slots of `barGraphData.mat` (see [Things to know](#step-3-things-to-know)).
9. After the fourth pass, writes the Excel files.

<a id="step-3-what-you-get"></a>

### What you get

| File | Contents |
|---|---|
| `LastExit.xlsx` | The numbers for Prism. One sheet, no headers, starting in cell A1. **87 rows x 90 columns** (derived from the code; compare with your run). Values are `log10(power / baseline)`. Layout below. |
| `fig3_Timecourses_data.xlsx` | Sheet `All dataEnds`: the same table as `LastExit.xlsx`, but **not transposed and in percent change from baseline**, starting in cell B2: 90 rows x 87 columns. Sheet `N+SzTime`: sample sizes and seizure durations, starting in cell B8. |
| `fig3_Timecourses_data_log.xlsx` | The same two sheets as above; `All dataEnds` holds `log10(power / baseline)`, `N+SzTime` is identical to the other file. |
| `barGraphData.mat` | Updated (see [Things to know](#step-3-things-to-know)). |

The `fig3_` in the names is left over from an earlier version of the figure; the names are typed in lines 955-960.

#### Layout of `LastExit.xlsx`

**Rows** are time bins, in four blocks (one per pass), with one row of zeros between the blocks:

| Rows | Pass | Counted per |
|---|---|---|
| 1-21 | Spared | seizure |
| 22 | (zeros) | |
| 23-43 | Impaired | seizure |
| 44 | (zeros) | |
| 45-65 | Spared | patient |
| 66 | (zeros) | |
| 67-87 | Impaired | patient |

Within a block the 21 rows are the 10-second bins: rows 1-3 are the baseline (-30 to 0 s before onset) and rows 4-21 are 0 to 180 s after onset. The script does not write the time itself: you create the time axis in Prism.

**Columns** are six groups of 15 columns:

| Columns | Group |
|---|---|
| A-O | IF: ipsilateral frontal |
| P-AD | IEF: ipsilateral extra-frontal |
| AE-AS | CF: contralateral frontal |
| AT-BH | CEF: contralateral extra-frontal |
| BI-BW | Onset: frontal electrodes involved in the seizure onset |
| BX-CL | Outside onset: frontal electrodes not involved in the onset |

Within each group of 15 columns:

| Position in the group | Contents |
|---|---|
| 1-7 | **Mean** of delta, theta, alpha, beta, gamma, high gamma (50-58 and 62-115 Hz), ultra gamma (50-75 Hz) |
| 8-14 | **SEM** of the same seven bands, in the same order |
| 15 | Empty (NaN) |

For example, the mean delta of the ipsilateral frontal group is column A, and the SEM of the beta band of the contralateral extra-frontal group is column AT + 10 = BD.

#### Layout of sheet `N+SzTime`

Starting in cell B8, two rows for each pass (with an extra row of zeros between passes): rows 8-9 spared/seizures, 11-12 impaired/seizures, 14-15 spared/patients, 17-18 impaired/patients. Six columns (B-G) in the order IF, IEF, CF, CEF, Onset, Outside onset.

| Row of the pair | Contents |
|---|---|
| First | Number of seizures (or patients, for the patient passes) that contribute to the group |
| Second | Average seizure duration in seconds (from the start and end times in the Excel sheet of Step 2) |

**Check your run with these upper limits (original dataset):** the first row should not exceed 24 (spared, seizures), 27 (impaired, seizures), 11 (spared, patients) and 16 (impaired, patients).

<a id="step-3-things-to-know"></a>

### Things to know

- **Run in a clean session.** The variables are cleared between passes only when a variable called `data` exists, and this script never creates one. Type `clear all` before you run.
- **`complete = false` does nothing useful here.** The power calculation itself lives in Step 2. If your data, the Excel sheets or the settings change, redo Step 2 first, then run this script again.
- **The settings of Step 2 must match.** `analysis`, `tneg` and `tpos` here are only copies. They do not change what is in `dataPower*.mat`.
- **Patient names must differ in their first four characters (DS-5).** If they do not, patients are silently merged. For `type = 'Pt'` the result must also agree with `combo` (DS-4).
- **Counts for Onset and Outside onset.** In sheet `N+SzTime`, the sample size and duration of the Onset and Outside-onset columns are copies of the IF values. They are not counted separately.
- **Duration is averaged per patient.** The average seizure duration is calculated per patient first and then across patients, in the seizure passes as well as in the patient passes.
- **The SEM rows in the log files are not a real SEM.** `LastExit.xlsx` and the `_log` file apply `log10(x/100 + 1)` to the SEM rows as well, which does not give the standard error of the log values. [please confirm how you use these rows in Prism, or whether the error bars come from the percent file.]
- **The separator columns and rows contain 0, not empty cells.** MATLAB fills the gaps between the four passes with zeros. They stay 0 after the log transform (`log10(0/100 + 1) = 0`). Leave them out when you import into Prism.
- **A short baseline.** The lobe arrays are filled from the left. A seizure with less than 30 s of recording before onset would therefore be shifted in time [please confirm for your data; all seizures of the original dataset are assumed to have a full 30 s baseline].
- **`barGraphData.mat` is updated.** Each pass fills the 10-second slots of Step 2's `barConsensus` for its cohort and type (slot 6: seizures/spared, 7: seizures/impaired, 12: patients/spared, 13: patients/impaired, see the Step 2). These are the same numbers Step 2 calculates, so if the Step 2 settings are the same nothing changes. The file is saved after every pass. Comment out the two `save barGraphData.mat` lines (652 and 728) if you do not want the file to change.
- **A label typo.** At line 815 the label of the third lobe group is `'IF'`; it should read `'CF'`. It is only a label and no result depends on it.
- **Some intermediate arrays are still computed but not exported** (for example the summaries `eegHistBase` and `eegHistSz`, and the baseline, seizure and post-ictal columns 8-13 of `spaSzTC`). They were left in place because removing them would mean editing lines of working code; they do not affect the exported files.

### Troubleshooting

| What you see | What it usually means |
|---|---|
| `Unable to find file or directory 'dataPowerSpa.mat'` | Step 2 has not been run with `which = 2` (or `3`) and `complete = false`, or the file is not in the current folder (DS-2). |
| `Index exceeds the number of array elements` at the lines with `(1:4)` (about 736 and 908) | A patient name is shorter than four characters (DS-5). |
| The number of patients is wrong (or all seizures are one patient) | Names start with the same four characters (DS-5), or `combo` does not match (DS-4). |
| `Index exceeds matrix dimensions` or `Unable to perform assignment` around the lines with `3:26`, `3:29`, `28` or `31` | The typed seizure counts do not match your cohort (DS-3). |
| `Dimensions of arrays being concatenated are not consistent` in the `dataEndTC` or `dataEndLobe` lines (about 515-550 and 860-900) | `focus` was set to `true`, or the time windows were changed (AS-1, AS-2, AS-3). |
| `Undefined function 'nanmean'` | The Statistics and Machine Learning Toolbox is not installed. |
| An error in `xlswrite`, or a file that cannot be written | An output file is open in Excel, or Excel is not available on your system. Close the file, or replace `xlswrite` with `writematrix` [please confirm]. |
| Everything is NaN for one group | The group has no electrodes in any seizure of the cohort (check the electrode lists in the Step 2 workbook). |

<a id="step-3-using-lastexitxlsx-in-graphpad-prism"></a>

### Using LastExit.xlsx in GraphPad Prism

[add your Prism instructions here: how to import `LastExit.xlsx`, how the 4 x 21 blocks and the 6 x 15 columns are arranged in the Prism table, how the time axis is created, which columns are plotted as mean and which as error, and how the figure is formatted.]

### Privacy note

The Excel files written by this script contain only numbers: no patient names, file names or dates. They are summary statistics over groups of seizures or patients, but check your institution's rules if a group contains only a few patients. `dataPowerSpa.mat`, `dataPowerImp.mat` and `barGraphData.mat` **do** contain patient names and EDF file names (see the Step 2). **Do not upload them, or any workbook or `data.mat`, to a public repository.** If you want to show the input format, use a workbook with made-up names, file names and dates.

### Credits

Step 3 script: [add author and citation here].

<a id="step-4"></a>

## Step 4: Making the time-course figure from LastExit.xlsx

At the end of Step 3 the script creates an Excel file called **`LastExit.xlsx`**. This page explains, in simple words:

1\. what is inside it,

2\. what "seizure-based" and "patient-based" mean,

3\. how to copy the numbers into GraphPad Prism and which settings to use.

**Tip:** open **`LastExitMeaning .xlsx`** next to this page. It is the same table as LastExit.xlsx, but with labels added (what each row and column is) and the numbers shown as percent, so it is easy to read. LastExit.xlsx has no labels at all, so use LastExitMeaning .xlsx to find your way around.

### 1. What is in LastExit.xlsx?

Think of it as one big table. Every number answers the same question:

> **"How much did the power of this brain wave change, in this part of the brain, at this moment of the seizure?"**

#### Rows = time

- Each row is a **10-second step**.

- 21 rows make one complete picture of a seizure: 3 rows **before** the seizure (baseline) and 18 rows **after** it starts.

- The times are −25, −15, −5, 5, 15, … 175 seconds (0 = seizure start). The times are **not** written in LastExit.xlsx. You type them into Prism yourself.

The table has **4 pictures** (blocks of 21 rows), one under the other, each separated by a row of zeros:

| **Rows in LastExit.xlsx** | **What it shows**                    |
|---------------------------|--------------------------------------|
| 1 – 21                    | **Spared** seizures, seizure-based   |
| 23 – 43                   | **Impaired** seizures, seizure-based |
| 45 – 65                   | **Spared** seizures, patient-based   |
| 67 – 87                   | **Impaired** seizures, patient-based |

(In LastExitMeaning .xlsx everything sits two rows lower and one column to the right, because of the labels.)

#### Columns = brain region + brain wave

- The table has **6 brain-region groups**, each 15 columns wide.

- In each group, the first **7 columns are the average change**, the next **7 columns are the error (SEM)** of those same averages, and the last column is empty.

- The 7 brain waves are always in this order: **delta, theta, alpha, beta, gamma, high gamma, ultra gamma**.

| **Brain region**            | **Columns** | **Average (delta … ultra gamma)** | **Error (delta … ultra gamma)** |
|-----------------------------|-------------|-----------------------------------|---------------------------------|
| Ipsilateral frontal         | A – O       | A B C D E F G                     | H I J K L M N                   |
| Ipsilateral extra-frontal   | P – AD      | P Q R S T U V                     | W X Y Z AA AB AC                |
| Contralateral frontal       | AE – AS     | AE AF AG AH AI AJ AK              | AL AM AN AO AP AQ AR            |
| Contralateral extra-frontal | AT – BH     | AT AU AV AW AX AY AZ              | BA BB BC BD BE BF BG            |
| Onset frontal               | BI – BW     | BI … BO                           | BP … BV                         |
| Outside-onset frontal       | BX – CL     | BX … CD                           | CE … CK                         |

*Ipsilateral* = same side of the brain as the seizure starts. *Contralateral* = the opposite side. *Frontal* = front of the brain, *extra-frontal* = everywhere else. *Onset frontal* = frontal electrodes that are part of where the seizure starts, *outside-onset frontal* = frontal electrodes that are not.

**Example:** you want the delta wave in the ipsilateral frontal region. The average is column **A**, its error is column **H**.

#### What do the numbers mean?

- **0 = no change** from baseline. Above 0 = more power than before the seizure. Below 0 = less.

- LastExit.xlsx keeps the numbers as a *logarithm* (a mathematical rescaling). That is hard to read, so **`LastExitMeaning .xlsx` shows the same numbers as percent** (for example 35 means 35 % more power). The figure in Prism is drawn with these percent numbers.

- If you only have LastExit.xlsx and want percent, type this in Excel next to the first number and drag it across: =(10^A1-1)\*100.

- A few cells say \#NUM! in LastExit.xlsx (shown as n/a in LastExitMeaning .xlsx). They are always in the high gamma or ultra gamma columns, which the figure does not use. You can ignore them.

### 2. Seizure-based or patient-based?

Imagine 3 patients. Patient 1 had **4** seizures. Patients 2 and 3 had **1** seizure each. That is 6 seizures in total.

|                                | **Seizure-based**                    | **Patient-based**                                                                 |
|--------------------------------|--------------------------------------|-----------------------------------------------------------------------------------|
| What counts as one data point? | One **seizure**                      | One **patient**                                                                   |
| How the average is made        | Add up all 6 seizures, divide by 6   | First average patient 1's 4 seizures into one number, then average the 3 patients |
| N (number of data points)      | 6                                    | 3                                                                                 |
| Who has most influence?        | Patients with many seizures          | Everybody equally                                                                 |
| Where in LastExit.xlsx         | Blocks 1 and 2 (rows 1–21 and 23–43) | Blocks 3 and 4 (rows 45–65 and 67–87)                                             |

Simple way to remember:

- **Seizure-based** = "What does a typical **seizure** look like?"

- **Patient-based** = "What does a typical **patient** look like?"

In the example data: spared = 24 seizures from 11 patients, impaired = 27 seizures from 16 patients.

**The example figure is seizure-based** (blocks 1 and 2).

*Spared* and *impaired* are the two groups of seizures that are compared. \[please confirm your definition in one sentence, for example: awareness was spared / impaired during the seizure.\]

### 3. Making the time-course figure in GraphPad Prism

In short: **we copy the numbers from `LastExit.xlsx` into GraphPad Prism, and Prism draws the time-course figure.** The example Prism file is Linear_timecourse.pzfx (GraphPad Prism 9 \[please confirm version\]). Each curve in the figure is one brain wave in one brain region.

**What to copy for each curve** (use the percent numbers, as shown in LastExitMeaning .xlsx, and only delta, theta, alpha, beta and gamma):

| **Prism column** | **What to put there**                                                                     |
|------------------|-------------------------------------------------------------------------------------------|
| **X**            | The times: −25, −15, −5, 5, 15 … (you type them)                                          |
| **Mean**         | The average column of this wave and region                                                |
| **SD**           | The error column of the same wave and region                                              |
| **N**            | Number of seizures in this region. Sheet N+SzTime of fig3_Timecourses_data.xlsx lists it. |

#### The three settings we used

|                       | **Setting in Prism**                                                                                                                              |
|-----------------------|---------------------------------------------------------------------------------------------------------------------------------------------------|
| **Data table format** | Kind of table: **XY**. X: **Enter X values**. Y: **Enter and plot error values calculated elsewhere**, with **Mean, SD, N**.                      |
| **Graph type**        | Graph family **XY**, third picture: **Connecting line with error bars**. Plot: **Mean and error**, **SEM**.                                       |
| **Graph format**      | No symbols, no bars, no area fill. Error bars on, direction **Both**. Connecting line on, **2 pt**, connecting the means. Left Y axis. No legend. |

#### What the data table looks like

Each curve takes three columns (Mean, SD, N). The times are in the X column on the left. The example shows the first 10 time points (−25 to 65 seconds).

<img src="docs/images/step4-image1.png" style="width:6.3in;height:1.50384in" />

#### What the graph type window looks like

<img src="docs/images/step4-image2.png" style="width:4.2in;height:4.68953in" />

The graph in the picture is one brain region, "Contralateral Frontal", with the five waves in five colours. The Y axis is titled "Fractional Change of Power" and the X axis "Time(Second)". Make one graph per region.

#### Good to know

- Curves with a very small N (for example 3) are not reliable. Read them with care.

- The example Prism file also has an older table called Original (up to 285 seconds). The current script gives 21 rows (up to 175 seconds).

- In the example file the names of the impaired curves contain a typo (Fronta/lImpaired). Correct it if you reuse the file.

<a id="step-5"></a>

## Step 5: Data for the bar-graph (histogram) figure

This step turns the band-power results of [Step 2](#step-2) into the numbers behind the bar-graph figure. For every seizure (or every patient) it measures how much the power of each frequency band changed, compared with the baseline, **during the seizure** (ictal) and **after the seizure** (post-ictal). It does this for the whole brain, for the frontal and the extra-frontal regions, and for the frontal electrodes that are, or are not, part of the seizure onset. The numbers are written to one Excel file, and GraphPad Prism turns them into the figure.

> This is the fifth step of the analysis pipeline. It needs the files made in [Step 2](#step-2) (`dataPower.mat`, `dataPowerSpa.mat`, `dataPowerImp.mat`). It does not read any EEG and it does not read any Excel workbook. It is independent of Step 3 and Step 4.

**Important:** like the other steps, this script was written for one specific dataset. Several parts (the two cohorts, the typed number of seizures, the table that assigns seizures to patients, the way patients are told apart by their names, the region scheme) are built around that dataset and must be changed before you can use your own data. They are marked in the code with the tags `[DATASET-SPECIFIC DS-n]` and listed in [What you must change for your own data](#step-5-what-you-must-change-for-your-own-data). The numbers DS-n and AS-n in this README are **not** the same as in the other READMEs.

### What is in this step

| File | What it is |
|---|---|
| `Figure5.m` | The script. This is the one you run. |
| `script_changes.html` | A colour-coded view of what was removed or changed compared with the working copy of the script. Optional reading. |

### What you need

- MATLAB [add your version here]. The script uses `nanmean`, `nanstd` and `xlswrite`. `nanmean` and `nanstd` need the Statistics and Machine Learning Toolbox [please confirm]. `xlswrite` works best on Windows with Excel installed; without Excel it has limitations [please confirm for your setup]. In recent MATLAB releases `writematrix` is the recommended replacement.
- **The results of Step 2:** `dataPowerSpa.mat` (Step 2 run with `which = 2`) and `dataPowerImp.mat` (run with `which = 3`). The script also runs a pass over all seizures, which needs `dataPower.mat` (run with `which = 1`); you can skip it (see DS-1).
- Time and memory. [add a typical run time here]

### Folder layout

Everything is read from, and saved to, the MATLAB **current folder**. The script does not set any folder itself.

```
my_project/
├── quantAnalysis_noFigsWithoutBilaterals.m    <- Step 2
├── Figure5.m                                  <- run this (Step 5)
├── dataPower.mat                              <- made by Step 2 (which = 1; optional, see DS-1)
├── dataPowerSpa.mat                           <- made by Step 2 (which = 2)
├── dataPowerImp.mat                           <- made by Step 2 (which = 3)
├── barGraphDataLobe.mat                       <- created by this script (intermediate, contains names!)
├── fig4_BarGraphs_data.xlsx                   <- created by this script
└── fig4_BarGraphs_data_log.xlsx               <- created by this script
```

Make sure MATLAB's current folder is `my_project` before you run the script.

<a id="step-5-what-you-must-change-for-your-own-data"></a>

### What you must change for your own data

Search the script for the tag (for example `DS-4`) to find each place. Line numbers refer to `Figure5.m` as provided here.

| ID | What is specific to the original dataset | Where (line) | What to do |
|---|---|---|---|
| **DS-1** | **The cohorts and the six passes.** The script runs six passes: all / spared / impaired seizures, then all / spared / impaired patients. `which = 1` is all, `2` is spared and `3` is impaired. "Spared" and "impaired" are the two groups of the original study. The final Excel files only use the spared and the impaired passes. | 42-61 | If your groups differ, change the loop and the `which` values. If you do not need the "all" results, write `for a = [2 3 5 6]`; the typed numbers for `which == 1` (DS-3) can then be ignored [please confirm that you have tested this]. |
| **DS-2** | **Names of the Step 2 results.** `dataPower.mat`, `dataPowerSpa.mat` and `dataPowerImp.mat` are typed into the code. | 62-77 | Keep these names, or edit the `load` lines. They must be in the current folder. |
| **DS-3** | **Number of seizures.** The size of each cohort is typed into the code: 51 seizures in total (rows `3:53` of the sheet-4 table `dataElecHal`; `51`; `last = 55`), 24 spared (`3:26`; `last = 28`), 27 impaired (`3:29`; `last = 31`). The Excel output leaves room for 42 seizures or patients per block (the number `42`). | 83-90, 101, 178-185, 494-521 | Replace each count with your own: `3:26` and `3:29` are 2 + the number of seizures, `28` and `31` are 4 + the number of seizures. If one of your groups has more than 42 seizures, increase every `42` in the last section, or MATLAB reports a size mismatch in the last section (`Unable to perform assignment because the size of the left side is 7-by-42 ...`). |
| **DS-4** | **Which seizure belongs to which patient and group.** The table `combo` has one row per seizure of the full cohort, in the same order as the rows of the Step 2 results. Column 1 is the group (1 = impaired, 2 = spared), column 2 the patient number. It is used only for the patient passes. | 94-98 | Replace it with a table for your cohort (same rules as in Step 2: one row per seizure, seizures of one patient next to each other, patient numbers increasing). It must give the same patients as DS-5. |
| **DS-5** | **How patients are told apart.** Patients are recognised by their names in two ways. One uses the **first four characters** of the patient name, the other the **first word**. Both must give the same patients as `combo` (DS-4). | 267-271 (first four characters), 380-385 (first word) | Make sure that (a) every patient name is at least 4 characters long, (b) two different patients never start with the same four characters, and (c) the seizures of one patient are on consecutive rows. For example `Pt01`, `Pt02` ... works; `Patient1`, `Patient2` ... does **not**, because every name starts with `Pati` and all patients would be merged into one. |
| **DS-6** | **Brain-region scheme.** 16 regions, ipsilateral first (medial, lateral and orbital frontal; lateral and medial temporal; lateral and medial parietal; occipital), then the same 8 contralateral. The groups are given as column numbers: IF = regions 1-3, IEF = 4-8, CF = 9-11, CEF = 12-16. The final section picks the groups by position. | 153-155, 286-289, 468-490 | If you use another set of regions, change the labels, the lists in `inds` (lines 286-289) and the typed numbers 16, 7 and 54 in those lines. |
| **DS-7** | **Onset side coding.** The onset side is `L` or `R`. For left-onset seizures the right and left halves are swapped, so that regions read "ipsilateral" then "contralateral". | 186-192 | Use `L`/`R` in the Excel sheet that fed Step 2, or change the comparison in the code. |

#### Analysis settings you can change

These are choices made for the original analysis. They are not tied to the dataset. Keep them for a like-for-like analysis, or change them on purpose.

| ID | Setting | Default | Notes |
|---|---|---|---|
| **AS-1** | Epoch lengths | 30 s baseline, 180 s after onset, 65 s post-ictal | They are typed into the code (lines 123-148, 156, 211-215, 233-234), not set in one place. They must agree with the Step 2 settings (`tneg = 30`, `tpos = 180`). The post-ictal period is the last 5 s of the seizure plus the time after it, cut at 65 s in total. |
| **AS-2** | What is written | Ictal and post-ictal; five region combinations; log transform | Lines 432-531: `time = [2 3]` (2 = ictal, 3 = post-ictal), the list `{'A' 'F' 'E' 'in' 'out'}`, the sheet names `seizure` and `patient`, the file names, and the log transform `log10(x/100 + 1)`. The log file is only correct if Step 2 used the fractional change (`analysis = 'FC+lin'`). |

#### A short checklist for new data

1. Run Step 2 for your cohorts, so that `dataPowerSpa.mat` and `dataPowerImp.mat` exist (and, unless you skip it, `dataPower.mat`). Use the same 30 s baseline and 180 s window.
2. Replace the typed counts (DS-3) and the `combo` table (DS-4).
3. Check the patient names (DS-5) and the region scheme (DS-6).
4. Run in a clean MATLAB session.
5. Check the numbers of values in the output (see [What you get](#step-5-what-you-get)): 24 spared and 27 impaired seizures, 11 spared and 16 impaired patients in the original dataset.

### How to run it

1. Finish Step 2 for your cohorts (`complete = false`, `which = 2`, then `which = 3`, and `which = 1` if you want the "all" pass).
2. Make the changes in [What you must change for your own data](#step-5-what-you-must-change-for-your-own-data).
3. Start a **clean MATLAB session** (type `clear all`), because the script keeps variables from one pass to the next. Set the current folder to your project folder.
4. Open `Figure5.m` and click **Run**. There is no setting to choose: the six passes run one after another and print their progress in the Command Window (for example `3 time through`, and for the patient passes lines such as `spaSzTC - 2/6`).
5. When it finishes, `fig4_BarGraphs_data.xlsx` and `fig4_BarGraphs_data_log.xlsx` are in your folder. Use `fig4_BarGraphs_data.xlsx` in GraphPad Prism (see [Using the output in GraphPad Prism](#step-5-using-the-output-in-graphpad-prism)).

### What the script does

In plain words, for each of the six passes (all, spared, impaired, each for seizures and for patients):

1. **Loads** the Step 2 results of the cohort. For every seizure these contain the change from baseline of every electrode, second by second, from 30 s before to 180 s after the seizure onset.
2. **Cuts every seizure into three periods:** the baseline (30 s before onset), the seizure itself (ictal, from onset to the end of the seizure, at most 180 s) and the post-ictal period (the last 5 s of the seizure plus the time after it, at most 65 s).
3. **Sorts the electrodes into regions** (16 regions) and turns "right and left" into "ipsilateral and contralateral" using the onset side (DS-7).
4. **Groups the regions** into four larger groups: IF (ipsilateral frontal), IEF (ipsilateral extra-frontal), CF (contralateral frontal) and CEF (contralateral extra-frontal). It adds two groups of frontal electrodes defined by the seizure onset: those **involved** in the onset ("IFin") and those **not involved** ("IFout"). These come from sheet 4 of the Step 2 workbook.
5. **Averages** the percent change over the electrodes of the group (for each seizure), then over the time bins of each period, for each of the 7 frequency bands. For the patient passes, every patient ends up with one value, however many seizures the patient had (see [Step 4](#step-4), section 2, and [Things to know](#step-5-things-to-know)).
6. **Stores** the results of the six groups in `barGraphDataLobe.mat` (one slot for each combination of seizures/patients and all/spared/impaired).
7. **Writes the Excel files:** from the spared and the impaired slots it picks the ictal and the post-ictal values, combines the groups into five region combinations, and writes everything into one table.

The five region combinations are:

| Name in the code | Region combination | Made from |
|---|---|---|
| `A` | All | Ipsilateral: average of IF, IEF, IFin and IFout. Contralateral: average of CF and CEF. See [Things to know](#step-5-things-to-know). |
| `F` | Frontal | IF (ipsilateral), CF (contralateral) |
| `E` | Extra-frontal | IEF (ipsilateral), CEF (contralateral) |
| `in` | Onset | IFin (ipsilateral only) |
| `out` | Outside onset | IFout (ipsilateral only) |

<a id="step-5-what-you-get"></a>

### What you get

| File | Contents |
|---|---|
| `fig4_BarGraphs_data.xlsx` | The numbers for Prism, as **percent change from baseline**. Two sheets: `seizure` (one value per **seizure**) and `patient` (one value per **patient**). No headers; the table starts in cell B2. |
| `fig4_BarGraphs_data_log.xlsx` | The same two sheets as `log10(power / baseline)`. |
| `barGraphDataLobe.mat` | Intermediate results. **Contains the seizure file names and the patient names. Do not upload it.** |

#### How to read a sheet

Each sheet is built from **blocks**. One block answers one question, for example: *"For the spared seizures, how much did the delta, theta, ... power of the frontal regions on the side of the onset change during the seizure?"*

```
                 seizure 1   seizure 2   seizure 3   ...   (empty up to 42 columns)
  delta   (row 2)     12.5       -3.0        40.1
  theta   (row 3)      8.1        0.4        22.7
  alpha   (row 4)      ...
  beta    (row 5)
  gamma   (row 6)
  high gamma (row 7)
  ultra gamma (row 8)
```

- **Rows:** from row 2 down, the 7 frequency bands in this order: delta, theta, alpha, beta, gamma, high gamma, ultra gamma.
- **Columns:** one column per seizure (sheet `seizure`) or per patient (sheet `patient`). A block is **42 columns wide**; the unused columns on the right stay empty. In the original dataset a spared block holds 24 values (seizures) or 11 (patients), an impaired block 27 or 16.
- **Values:** percent change of power compared with the baseline, averaged over the whole period (ictal or post-ictal). 0 means no change. NaN (no data, for example no frontal onset electrodes) leaves an empty cell.

The blocks lie side by side. First come the **ipsilateral** blocks, then the **contralateral** blocks. The first column of each block is:

| Period | Region | Ipsilateral: impaired | Ipsilateral: spared | Contralateral: impaired | Contralateral: spared |
|---|---|---|---|---|---|
| Ictal | A (all) | B | AR | AFJ | AGZ |
| Ictal | F (frontal) | CH | DX | AIP | AKF |
| Ictal | E (extra-frontal) | FN | HD | ALV | ANL |
| Ictal | in (onset) | IT | KJ | none | none |
| Ictal | out (outside onset) | LZ | NP | none | none |
| Post-ictal | A (all) | PF | QV | APB | AQR |
| Post-ictal | F (frontal) | SL | UB | ASH | ATX |
| Post-ictal | E (extra-frontal) | VR | XH | AVN | AXD |
| Post-ictal | in (onset) | YX | AAN | none | none |
| Post-ictal | out (outside onset) | ACD | ADT | none | none |

Example: the delta values of the **spared** seizures, **ictal**, **ipsilateral frontal** are in row 2, starting in column `DX` (24 values, `DX` to `EU`).

The onset groups (`in`, `out`) exist only on the ipsilateral side, so there are 20 ipsilateral blocks and 12 contralateral blocks, 32 blocks in total (the last column is `AYS`). The files have no headers; the labels of the blocks are kept in the MATLAB variables `textOutputIP` and `textOutputCN` after the script has finished.

<a id="step-5-using-the-output-in-graphpad-prism"></a>

### Using the output in GraphPad Prism

[add your Prism instructions here: which blocks go into which graph, the table format, the graph type and the settings used for the bar-graph (histogram) figure.]

<a id="step-5-things-to-know"></a>

### Things to know

- **Run in a clean session.** The variables are not cleared between the passes, so type `clear all` before you run the script.
- **The settings of Step 2 must match.** The script reads the 30 s baseline and the 180 s window from the Step 2 results, but it has the numbers 30, 180 and 65 typed in (AS-1). The log files are only correct for the fractional change (`'FC+lin'`).
- **Three patient rules must agree.** The `combo` table (DS-4), the first four characters of the name (DS-5) and the first word of the name (DS-5) are used in different places. If they do not give the same patients, the patient columns are shifted or MATLAB reports a size error.
- **The "all" region combination.** For the ipsilateral side, `A` averages four groups: IF, IEF, IFin and IFout. IFin and IFout are parts of IF, so the ipsilateral frontal electrodes count more than once, while the contralateral `A` averages only CF and CEF. [please confirm that this is intended]
- **The post-ictal period of the onset groups.** For IF, IEF, CF and CEF the post-ictal period includes the last 5 s of the seizure. For IFin and IFout it starts when the seizure ends. [please confirm that this is intended]
- **The baseline is calculated but not written.** The three periods (baseline, ictal, post-ictal) are stored in `barGraphDataLobe.mat`, but the Excel files contain only ictal and post-ictal.
- **No standard error in the Excel files.** The files hold one value per seizure (or patient). Averages and error bars are calculated in Prism.
- **Seizures longer than 180 s.** The ictal period is cut at 180 s after onset. These seizures have no real post-ictal period: IFin and IFout get no value, and the other groups get only the last 5 s of the cut seizure. [please confirm]
- **Patient values.** Every patient gives one value, whatever the number of seizures. For IF, IEF, CF and CEF the value is the average over all electrodes of all seizures of the patient (a seizure with more electrodes counts a little more); for IFin and IFout it is the average of the patient's seizure values. [please confirm that this is intended]
- **Step 2 files are not changed.** Unlike Step 3, this script no longer updates `barGraphData.mat`.
- **The log transform.** `log10(x/100 + 1)` cannot be calculated if a value is -100 % or lower (MATLAB then returns a complex number). Check the log file if you see odd values.

### Troubleshooting

| Message or symptom | Likely cause |
|---|---|
| `Unable to find file or directory 'dataPowerSpa.mat'` | Step 2 has not been run for that cohort, or the current folder is wrong (DS-2). |
| `Index exceeds the number of array elements` in the lines with `dataElecHal(3:...)` or `dataLocal(i,2)` | The typed numbers of seizures (DS-3) do not match your cohort. |
| `Out of memory` | Close other programs; the Step 2 files are large (`eegFCend` holds the electrode data of every seizure). |
| `Unable to perform assignment because the size of the left side is 7-by-42 and the size of the right side is ...` | A block has more than 42 values (DS-3). |
| `Index exceeds ...` in the `onOffGraphData{r,1}(1:4)` line | A patient name has fewer than 4 characters (DS-5). |
| `Unable to perform assignment because the size of the left side is ...` in the last section | The patient rules disagree (see Things to know). |
| `xlswrite` errors or warnings about the sheet | Excel is not installed or the file is open. Close the file, or use `writematrix` with the `'Sheet'` option. |

### Privacy note

The two Excel files contain only numbers: no patient names, file names or dates. They are summary values for individual seizures and patients, but check your institution's rules if your groups are small. `barGraphDataLobe.mat` **does** contain the seizure file names (seizure passes) and the patient names (patient passes), and so do the Step 2 results (see the Step 2). **Do not upload them, or any workbook or `data.mat`, to a public repository.** If you want to show the input format, use a workbook with made-up names, file names and dates.

### Credits

[add author, contact and citation here]

<a id="step-6"></a>

## Step 6: The Figure 5 output and the bar-graph (histogram) figure

In Step 5, Figure5.m writes an Excel file, fig4_BarGraphs_data.xlsx. This page explains, in plain words:

1.  what is inside that file and how to read it,

2.  how to interpret the numbers,

3.  how to copy them into GraphPad Prism and make the bar-graph (histogram) figure,

4.  how the same numbers can be used for quantitative analysis (statistics).

**Tip:** open fig4_BarGraphs_data_labelled.xlsx next to this page. It is the same table as fig4_BarGraphs_data.xlsx, with labels added (the name of every block, the seizure or patient numbers and the frequency bands), so that you can see what each column is. fig4_BarGraphs_data.xlsx itself has no labels at all.

### 1. What is in the Figure 5 output

Every number in the file answers the same question:

> **"How much did the power of this frequency band change, compared with the baseline, in this part of the brain, in this seizure (or patient), during this period?"**

#### Files and sheets

| **File**                 | **What it holds**                                                                                                     |
|--------------------------|-----------------------------------------------------------------------------------------------------------------------|
| fig4_BarGraphs_data.xlsx | The numbers as **percent change from baseline**. 100 means the power doubled, 0 means no change, -50 means it halved. |
| sheet seizure            | One value per **seizure**.                                                                                            |
| sheet patient            | One value per **patient**. Same layout as seizure, with fewer columns used.                                           |

#### Rows and columns

- **Rows:** the table starts in cell **B2**. Rows 2 to 8 are the seven frequency bands: delta, theta, alpha, beta, gamma, high gamma, ultra gamma. The bar graph only uses the first five (rows 2 to 6).

- **Columns:** the table is built from **blocks**, each **42 columns wide**. One block is one comparison (for example "frontal regions, same side as the onset, during the seizure, spared seizures"). Inside a block, **each column is one seizure** (sheet seizure) **or one patient** (sheet patient). Unused columns at the right end of a block stay empty.

- **Empty cells** mean that there is no value for that seizure or patient (for example, the electrodes of that region were not recorded, or the band was excluded as artifact).

|               | **Seizure 1** | **Seizure 2** | **Seizure 3** | **...** | **(empty up to column 42)** |
|---------------|---------------|---------------|---------------|---------|-----------------------------|
| Delta (row 2) | 202.9         | 122.3         | 9.4           |         |                             |
| Theta (row 3) | 193.9         | 140.4         | 16.6          |         |                             |
| Alpha (row 4) | ...           | ...           | ...           |         |                             |
| ...           |               |               |               |         |                             |

*One block (numbers are an example).*

#### The block names (headers)

Every block has a name made of four parts: **region - period - side - seizure group**, for example F-ictal-ipsi-spa.

| **Part**      | **Code**  | **Meaning**                                                                          |
|---------------|-----------|--------------------------------------------------------------------------------------|
| Region        | A         | All regions (see "Things to know")                                                   |
|               | F         | Frontal                                                                              |
|               | E         | Extra-frontal (temporal, parietal, occipital)                                        |
|               | in        | Frontal electrodes that are part of the seizure onset                                |
|               | out       | Frontal electrodes that are not part of the seizure onset                            |
| Period        | ictal     | During the seizure (from onset to the end of the seizure, at most 180 s)             |
|               | postictal | After the seizure (the last 5 s of the seizure plus the time after it, at most 65 s) |
| Side          | ipsi      | Same side of the brain as the seizure onset                                          |
|               | contra    | Opposite side                                                                        |
| Seizure group | imp       | Impaired seizures                                                                    |
|               | spa       | Spared seizures                                                                      |

There are 32 blocks. The onset regions in and out exist only on the ipsilateral side. The table below lists all of them, with the column where each block starts and the number of values in the example data (delta row).

| **Region / side / group** | **Ictal block starts at** | **Post-ictal block starts at** | **Seizures** | **Patients** |
|---------------------------|---------------------------|--------------------------------|--------------|--------------|
| A ipsi imp                | B                         | PF                             | 27           | 16           |
| A ipsi spa                | AR                        | QV                             | 24           | 11           |
| F ipsi imp                | CH                        | SL                             | 27           | 16           |
| F ipsi spa                | DX                        | UB                             | 24           | 11           |
| E ipsi imp                | FN                        | VR                             | 27           | 16           |
| E ipsi spa                | HD                        | XH                             | 24           | 11           |
| in ipsi imp               | IT                        | YX                             | 27           | 16           |
| in ipsi spa               | KJ                        | AAN                            | 24           | 11           |
| out ipsi imp              | LZ                        | ACD                            | 27           | 16           |
| out ipsi spa              | NP                        | ADT                            | 24           | 11           |
| A contra imp              | AFJ                       | APB                            | 13           | 9            |
| A contra spa              | AGZ                       | AQR                            | 8            | 4            |
| F contra imp              | AIP                       | ASH                            | 13           | 9            |
| F contra spa              | AKF                       | ATX                            | 8            | 4            |
| E contra imp              | ALV                       | AVN                            | 12           | 8            |
| E contra spa              | ANL                       | AXD                            | 3            | 2            |

Each block is 42 columns wide, so the next block starts 42 columns further on (the blocks lie side by side; first all ipsilateral blocks, then the contralateral blocks). **Example:** the delta values of the spared seizures, during the seizure, frontal, same side as the onset, are in row 2, starting in column DX (24 values).

### 2. How to interpret the numbers

#### What a value means

- A value is the **average change of power during one period, compared with the 30-second baseline before the seizure**, for one seizure (or patient) and one frequency band, averaged over the electrodes of the region.

- **0** = no change; **100** = the power doubled; **-50** = the power halved.

- A big positive value in the delta band during the seizure means: slow-wave power was much higher during the seizure than before it.

#### What the columns of the comparison mean

| **Comparison**               | **Which blocks**                                                  | **What it tells you**                                                                                                   |
|------------------------------|-------------------------------------------------------------------|-------------------------------------------------------------------------------------------------------------------------|
| Spared vs impaired           | The spa and imp blocks of the same region, period and side        | Whether the power change differs between the two groups of seizures                                                     |
| Ictal vs post-ictal          | The ictal and postictal blocks of the same region, side and group | How the change evolves from the seizure to the period after it                                                          |
| Ipsilateral vs contralateral | The ipsi and contra blocks of the same region, period and group   | Whether the change is stronger on the side of the onset                                                                 |
| Frontal vs extra-frontal     | F and E                                                           | Whether the change is local to the frontal lobe or widespread                                                           |
| Onset vs outside onset       | in and out                                                        | Whether the change is stronger in the frontal electrodes that generate the seizure than in the other frontal electrodes |
| Frequency bands              | The rows (delta ... gamma)                                        | Which brain rhythms change most                                                                                         |

#### Seizure-based or patient-based

The sheet seizure has one value per **seizure**, so a patient with many seizures has more influence. The sheet patient has one value per **patient**, so every patient counts once. See the Step 4 and Step 5 for details. Use the sheet that fits your question: "what does a typical seizure look like?" or "what does a typical patient look like?".

### 3. Making the bar-graph (histogram) figure in GraphPad Prism

In short: **we copy the numbers from the Figure 5 output into GraphPad Prism, and Prism draws the bar graph.** The example file is Histogram.pzfx (GraphPad Prism 8.4.3 \[please confirm version\]).

#### What to copy

| **Prism**     | **What to put there**                                                                                                                                           |
|---------------|-----------------------------------------------------------------------------------------------------------------------------------------------------------------|
| Table         | One table. Each **block** of the Excel file becomes one **data set** (one "Group" in Prism).                                                                    |
| Row titles    | The five bands: Delta, Theta, Alpha, Beta, Gamma (rows 2 to 6 of the Excel file).                                                                               |
| Replicates    | The values of the block: one **column per seizure** (sheet seizure) or per patient. 42 columns per block. Copy the whole 42-column block, empty cells included. |
| Data set name | The block name, for example A-ictal-ipsi-imp.                                                                                                                   |

#### The three settings we used

|                       | **Setting in Prism**                                                                                                                                                                                                                                        |
|-----------------------|-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|
| **Data table format** | Kind of table: **Grouped**. Y: **Enter 42 replicate values in side-by-side subcolumns**.                                                                                                                                                                    |
| **Graph type**        | Graph family **Grouped**, tab **Summary data**, second picture: **Separated bar graph**. Plot: **Mean with SEM**.                                                                                                                                           |
| **Graph format**      | Y axis title "Fractional Change of Power"; one set of bars for every data set; the five bands on the X axis; bar colour and line thickness as you like. \[add your graph format settings here: bar colours, border thickness, error bar style, axis range\] |

Because Prism receives the individual values (not a mean you calculated), it calculates the mean and the standard error (SEM) itself. Nothing is calculated twice.

#### Step by step

**Step 1.** Open GraphPad Prism and create a new **Grouped** table.

**Step 2.** In *Format Data Table* choose **Enter 42 replicate values in side-by-side subcolumns** (screenshot 1).

**Step 3.** Type the five band names (Delta ... Gamma) in the row titles. Name each data set with its block name (screenshot 2).

**Step 4.** In Excel, select the 42-column block of one data set (rows 2 to 6) and paste it into the matching data set. Repeat for every block you want to show.

**Step 5.** Click *Change Graph Type*. Choose the family **Grouped**, the tab **Summary data**, the second picture (**Separated bar graph**) and **Mean with SEM** (screenshot 3).

**Step 6.** Make one graph for every comparison you want to show (for example impaired and spared ictal frontal, same side as the onset). Format the bars, add the axis titles, and export with *File \> Export*.

<img src="docs/images/step6-image1.png" style="width:3.6in;height:3.52403in" />

*Screenshot 1: Format Data Table. Grouped table with 42 replicate values in side-by-side subcolumns.*

<img src="docs/images/step6-image2.png" style="width:6.3in;height:1.85649in" />

*Screenshot 2: the data table. Row titles are the bands; each data set is one block (here A-ictal-ipsi-imp); each column is one seizure.*

<img src="docs/images/step6-image3.png" style="width:3.6in;height:3.96771in" />

*Screenshot 3: Change Graph Type. Grouped, Summary data, Separated bar graph, Mean with SEM. The preview shows the five bands.*

### 4. Using the output for quantitative analysis

The Excel file holds **one value per seizure (or patient), band, region and period**, so the same numbers that make the figure can be used for statistics. You do not need Prism for this; Excel, Prism, R, Python or MATLAB all work.

### 5. Things to know

- **The block "A" (all regions).** On the ipsilateral side it averages four groups (frontal, extra-frontal, onset and outside onset), where onset and outside onset are parts of the frontal group. On the contralateral side it averages only frontal and extra-frontal. \[please confirm that this is intended\] See the Step 5.

- **Post-ictal period.** For the groups F, E and A it includes the last 5 s of the seizure. For in and out it starts when the seizure ends. \[please confirm that this is intended\]

- **The baseline is not in the file.** Only the ictal and post-ictal values are written.

- **Few contralateral values.** Only some seizures have electrodes on the contralateral side, so the contralateral blocks are much smaller.

- **Seizures longer than 180 s** are cut at 180 s after onset.
