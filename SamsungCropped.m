clc; clear; close all;

%% 1. Path Management
% Add the folder containing your functions to the MATLAB path
funcPath = 'C:\Users\Juliette\OneDrive\Documents\Electrical Engineering\Year 3 Semester 1\Team Project';
addpath(funcPath);

% Folder with 10-second CSVs
folderPath = 'C:\Users\Juliette\OneDrive\Documents\Electrical Engineering\Year 3 Semester 1\Team Project\Readings\Samsung Watch Readings\Samsung All (Good) Recordings\10 Second CSV';

files = dir(fullfile(folderPath, '*.csv')); 
numFiles = length(files);

%% Define the list of filenames that need exception detectors 

exceptionONES = {'P55_1_S_20_M_10sec', 'P55_2_S_20_M_10sec', 'P55_3_S_20_M_10sec','P38_1_S_20_F_PR_10sec', 'P38_2_S_20_F_PR_10sec', 'P38_3_S_20_F_Inc_10sec', 'P60_2_S_47_M_Inc_10sec'};
exceptionTWOS = {'P67_2_S_20_F_10sec', 'P67_3_S_20_F_10sec', 'P67_1_S_20_F_10sec'};
exceptionTHREES = { 'P18_1_S_18_F_10sec', 'P18_2_S_18_F_10sec', 'P18_3_S_18_F_10sec'};
exceptionFOURS = {'P15_1_S_22_M_10sec', 'P15_2_S_22_M_Inc_10sec', 'P15_3_S_22_M_10sec'};


%% 2. Initialization & Pre-allocation
bw3dB = zeros(numFiles, 1);
average = zeros(numFiles, 1);
maximum = zeros(numFiles, 1);
minimum = zeros(numFiles, 1);
standarddev = zeros(numFiles, 1);
twostandarddev = zeros(numFiles, 1);
fileID = strings(numFiles, 1);
filename = 'SamsungECGMetrics.xlsx'; %Create tables in excel

% Average Metric per signal table initialisation
medRRS = zeros(numFiles, 1);
medHRS = zeros(numFiles, 1);
medPRS = zeros(numFiles, 1);
medQRSS = zeros(numFiles, 1);
medQTcFS = zeros(numFiles, 1);
summaryfilename = 'SamsungWatchMetricsMedians1.xlsx';

Fs = 500; % Standardised sampling frequency

% Variance per signal table initialisation
varRRS = zeros(numFiles, 1);
varHRS = zeros(numFiles, 1);
varPRS = zeros(numFiles, 1);
varQRSS = zeros(numFiles, 1);
varQTcFS = zeros(numFiles, 1);
summaryfilename2 = 'SamsungWatchMetricsVariance1.xlsx';

%% Processing Loop
for k = 1:numFiles
    fullPath = fullfile(folderPath, files(k).name);
    [~, sheetName, ~] = fileparts(files(k).name);
    fileID(k) = sheetName;

    % Accessing the CSV as a raw matrix (since it has no headers)
    data = readmatrix(fullPath);
    ecg = data(:, 1);        % Takes the first column as ECG amplitude
    
    % Generate Time Vector manually 
    N = length(ecg);
    t = (0:N-1)' / Fs; 

   
    %% 4th Order Butterworth Bandpass WITH EDGE-PADDING (0.5 - 40 Hz)

    lowCut = 0.5;
    highCut = 40;
    
    [b, a] = butter(4, [lowCut, highCut]/(Fs/2), 'bandpass');
    
    % Define padding length (1 second) 
    pad_len = Fs;
    
    % Safety check 
    if length(ecg) <= 2*pad_len
        warning('Signal too short for padding. Skipping padding.');
        ecg_filtered = filtfilt(b, a, ecg);
    else
        % Create mirrored edges 
        prefix = flipud(ecg(1:pad_len));
        suffix = flipud(ecg(end-pad_len+1:end));
    
        % Extend signal 
        extended_sig = [prefix; ecg; suffix];
    
        % Filter extended signal 
        temp_filtered = filtfilt(b, a, extended_sig);
    
        % Remove padding 
        ecg_filtered = temp_filtered(pad_len+1 : end-pad_len);
    end
    
    % Replace original ECG with filtered version
    ecg = ecg_filtered;

    %% Detecting peaks based on filename categories
    if ismember(sheetName, exceptionONES)
        % Uses the S-first detector (for P38, P55)
        [R_idx, Q_idx, S_idx, P_idx, T_idx] = detectECGEXCPS(ecg, Fs);
         
    elseif ismember(sheetName, exceptionTWOS)
        % Uses the specialized Sharpness/Width detector (for P67 2 and 3)
        [R_idx, Q_idx, S_idx, P_idx, T_idx] = detectECGP67S(ecg, Fs);
     
    elseif ismember (sheetName, exceptionTHREES)
         % Uses the specialized Sharpness/Width detector (for P18)
        [R_idx, Q_idx, S_idx, P_idx, T_idx] = detectECGP18S(ecg, Fs);
    elseif ismember (sheetName, exceptionFOURS)
        % Uses the specialized Sharpness/Width detector (for P15)
        [R_idx, Q_idx, S_idx, P_idx, T_idx] = detectECGP15S(ecg, Fs);
     else
        % Uses the standard peak detector for all other signals
        [R_idx, Q_idx, S_idx, P_idx, T_idx] = detectECGpeaks(ecg, Fs);
    end

    %% Calculating Metrics
    [RR_vec, HR_vec, QTcF_vec, QRS_vec, PR_vec] = ...
        calculatePhysioMetrics(R_idx, Q_idx, S_idx, P_idx, T_idx, t, Fs);

    %% Plotting detected peaks
    validP = ~isnan(P_idx); 
    validT = ~isnan(T_idx);

    figure('Name', sheetName);
    plot(t, ecg)
    hold on

    plot(t(R_idx), ecg(R_idx), 'ro') 
    plot(t(Q_idx), ecg(Q_idx), 'go') 
    plot(t(S_idx), ecg(S_idx), 'mo') 

    % Only plot P and T if they were actually detected
    if any(validP)
        plot(t(P_idx(validP)), ecg(P_idx(validP)), 'co') 
    end
    if any(validT)
        plot(t(T_idx(validT)), ecg(T_idx(validT)), 'yo') 
    end

    title("Marked Important Peaks - " + sheetName, 'Interpreter', 'none')
    xlabel('Time (s)')
    ylabel('ECG (mV)')
    legend('ECG','R','Q','S','P','T')
    grid on

     %% Excel: metrics as columns (aligned by NaN)
     maxLen = max([length(RR_vec), length(HR_vec), length(PR_vec), length(QRS_vec), length(QTcF_vec)]);     % Finds the longest vector among metrics
     RR_vec(end+1:maxLen)   = NaN; % Pad with NaN values to match maxLen so columns align
     HR_vec(end+1:maxLen)   = NaN;
     PR_vec(end+1:maxLen)   = NaN;
     QRS_vec(end+1:maxLen)  = NaN;
     QTcF_vec(end+1:maxLen) = NaN;

     % Create table 
     TB = table(RR_vec, HR_vec, PR_vec, QRS_vec, QTcF_vec,  'VariableNames', {'RR','HR','PR','QRS','QTcF'});

     %Export the table to excel with sheets named after each file
     writetable(TB, filename, 'Sheet', sheetName, 'WriteMode', 'overwritesheet');

    %% Calculate Median per Metric for each specific signal for Excel Sheet 2
    mRR = median(RR_vec, 'omitnan');
    mHR = median(HR_vec, 'omitnan');
    mPR = median(PR_vec, 'omitnan');
    mQRS = median(QRS_vec, 'omitnan');
    mQTcF = median(QTcF_vec, 'omitnan');

    % Store these in our arrays for the separate excel file 
    medRRS(k) = mRR;
    medHRS(k) = mHR;
    medPRS(k) = mPR;
    medQRSS(k) = mQRS;
    medQTcFS(k) = mQTcF;

    %% Calculate Variance per Metric for each specific signal
    vRR = var(RR_vec, 'omitnan');
    vHR = var(HR_vec, 'omitnan');
    vPR = var(PR_vec, 'omitnan');
    vQRS = var(QRS_vec, 'omitnan');
    vQTcF = var(QTcF_vec, 'omitnan');

    % Store these in our arrays for the separate excel file 
    varRRS(k) = vRR;
    varHRS(k) = vHR;
    varPRS(k) = vPR;
    varQRSS(k) = vQRS;
    varQTcFS(k) = vQTcF;

    %% Frequency-domain analysis
    F = fft(ecg);
    Fshift = fftshift(F);
    f_vec = linspace(-Fs/2, Fs/2, N);
    mag = abs(Fshift);

    % Determining Bandwidth 
    magdB = 20*log10(mag / max(mag));
    idx_bw = magdB >= -3;
    bw3dB(k) = max(f_vec(idx_bw)) - min(f_vec(idx_bw));

   %% Statistics
    average(k) = mean(ecg);
    maximum(k) = max(ecg);
    minimum(k) = min(ecg);
    standarddev(k) = std(ecg);
    twostandarddev(k) = 2 * standarddev(k);
end

avgmean = mean(average);
avgmax = mean(maximum);
avgmin = mean(minimum);
avgstd = mean(standarddev);
avgstdtwo = mean(twostandarddev);
avgbw = mean(bw3dB);

ECGStats = table({files.name}', average, maximum, minimum, standarddev, twostandarddev, bw3dB, ...
    'VariableNames', {'Sample','Mean','Max','Min','Std1','Std2','Bandwidth'});

disp(ECGStats)

fprintf('\nAverage Statistics Across All ECG Recordings:\n');
fprintf('---------------------------------------------\n');
fprintf('Mean value        : %.4f\n', avgmean);
fprintf('Maximum value     : %.4f\n', avgmax);
fprintf('Minimum value     : %.4f\n', avgmin);
fprintf('Std deviation     : %.4f\n', avgstd);
fprintf('2× Std deviation  : %.4f\n', avgstdtwo);
fprintf('Bandwidth (Hz)    : %.4f\n', avgbw);

%% Creating Excel Sheet 2  
MasterMedianTable2 = table(fileID, medRRS, medHRS, medPRS, medQRSS, medQTcFS, ...
    'VariableNames', {'Signal_ID', 'Median_RR', 'Median_HR', 'Median_PR', 'Median_QRS', 'Median_QTcF'});

% Save second excel file
writetable(MasterMedianTable2, summaryfilename);

%% Creating Excel Sheet 4  
% Creates a table where each row is a different signal
MasterVariancesTable = table(fileID, varRRS, varHRS, varPRS, varQRSS, varQTcFS, ...
    'VariableNames', {'Signal_ID', 'Variance_RR', 'Variance_HR', 'Variance_PR', 'Variance_QRS', 'Variance_QTcF'});
writetable(MasterVariancesTable, summaryfilename2);
%% Creating Excel Sheet 3 with Final Results
% Extract Participant IDs 
fileIDCells = cellstr(fileID);
% Find characters before the FIRST underscore
participantIDs = cellfun(@(x) x(1:find(x=='_',1)-1), fileIDCells, 'UniformOutput', false);

% Create a Table with Signal Medians and IDs 
TempTable = table(participantIDs, medRRS, medHRS, medPRS, medQRSS, medQTcFS, ...
    'VariableNames', {'Participant', 'RR', 'HR', 'PR', 'QRS', 'QTcF'});
TempTable2 = table(participantIDs, varRRS, varHRS, varPRS, varQRSS, varQTcFS, ...
    'VariableNames', {'Participant', 'RR', 'HR', 'PR', 'QRS', 'QTcF'});
% Group by Participant and calculate the median for each metric 
ParticipantStats = groupsummary(TempTable, 'Participant', 'median');
ParticipantStats2 = groupsummary(TempTable2, 'Participant', 'median');

% Clean up the Table Names 
% Remove the 'median_' prefix added by groupsummary
ParticipantStats.Properties.VariableNames = ...
    strrep(ParticipantStats.Properties.VariableNames, 'median_', '');
ParticipantStats.GroupCount = []; % Remove the count column

ParticipantStats2.Properties.VariableNames = ...
    strrep(ParticipantStats2.Properties.VariableNames, 'median_', '');
ParticipantStats2.GroupCount = []; % Remove the count column

% Save as a final excel file 
finalFilename = 'SamsungWatchParticipantMediansF.xlsx'; 
writetable(ParticipantStats, finalFilename);

finalFilename2 = 'SamsungWatchParticipantMediansF2.xlsx';
writetable(ParticipantStats2, finalFilename2);

%% Running Paired T-tests

apple = readtable('AppleWatchParticipantMediansF.xlsx');
samsung = readtable('SamsungWatchParticipantMediansF.xlsx');
google = readtable('GoogleWatchParticipantMediansF.xlsx');

% Run paired tests
runPairedTTests(apple, samsung, 'Apple', 'Samsung');
runPairedTTests(apple, google, 'Apple', 'Google');
runPairedTTests(google, samsung, 'Google', 'Samsung');

%% Running Independent T-tests

% Load tables
samsung = readtable('SamsungWatchParticipantMediansF.xlsx');
medical = readtable('MedicalDatahMetricsMediansF.xlsx');

% Run test
runIndependentTTests(samsung, medical, 'Samsung');
