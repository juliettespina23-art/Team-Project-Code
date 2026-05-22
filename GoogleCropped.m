clc; close all; clear;

croppedLocation = "C:\Users\Juliette\OneDrive\Documents\Electrical Engineering\Year 3 Semester 1\Team Project\Readings\Google Watch Readings\Google All (Good) Recordings\10 Second CSV\cropped_readings_10s_all";
filePattern = fullfile(croppedLocation, "*_G_*.csv");
croppedFiles = dir(filePattern);

%% Initialisation
% Pre-allocate statistical arrays if you have a known number of files
numFiles = length(croppedFiles);
average = zeros(numFiles, 1);
maximum = zeros(numFiles, 1);
minimum = zeros(numFiles, 1);
standarddev = zeros(numFiles, 1);
bw3dB = zeros(numFiles, 1);
Fs_sw = 250; 

filename = 'GoogleECGMetrics.xlsx'; %Create tables in excel
fileID = strings(numFiles, 1); % Pre-allocate fileID as a column of strings

% Median Metric per signal table initialisation
medRRG = zeros(numFiles, 1);
medHRG = zeros(numFiles, 1);
medPRG = zeros(numFiles, 1);
medQRSG = zeros(numFiles, 1);
medQTcFG = zeros(numFiles, 1);
summaryfilename = 'GoogleWatchMetricsMedians1.xlsx';

% Variance per signal table initialisation
varRRG = zeros(numFiles, 1);
varHRG = zeros(numFiles, 1);
varPRG = zeros(numFiles, 1);
varQRSG = zeros(numFiles, 1);
varQTcFG = zeros(numFiles, 1);
summaryfilename2 = 'GoogleWatchMetricsVariance1.xlsx';

%% Define the list of filenames that need exception detectors 
exceptionONEG = {'P15_1_G_22_M_cropped', 'P15_2_G_22_M_cropped', 'P15_3_G_22_M_cropped','P55_2_G_20_M_cropped', 'P55_4_G_20_M_cropped', ...
                  'P38_1_G_20_F_cropped', 'P38_2_G_20_F_cropped', 'P38_3_G_20_F_cropped'};
exceptionTWOG = {'P67_1_G_20_F_inc_cropped', 'P67_2_G_20_F_cropped', 'P67_3_G_20_F_cropped'};

%% Looping through files
for i = 1 : numFiles
    %Read the signal
    fullPath = fullfile(croppedFiles(i).folder, croppedFiles(i).name);
    [~, sheetName, ~] = fileparts(croppedFiles(i).name); 
    fileID(i) = string(sheetName); % Store the current signal name

    signal = readmatrix(fullPath);
    if size(signal, 1) == 1, signal = signal'; end % Ensure column vector
    
    % Create time vector for this specific signal
    N_sw = length(signal);
    t = (0:N_sw-1) / Fs_sw;

   
    %% 4th Order Butterworth Bandpass WITH EDGE-PADDING (0.5 - 40 Hz)

    lowCut = 0.5;
    highCut = 40;
    
    [b, a] = butter(4, [lowCut, highCut]/(Fs_sw/2), 'bandpass');
    
    % Define padding length (1 second) 
    pad_len = Fs_sw;
    
    % Safety check 
    if length(signal) <= 2*pad_len
        warning('Signal too short for padding. Skipping padding.');
        ecg_filtered = filtfilt(b, a, signal);
    else
        % Create mirrored edges 
        prefix = flipud(signal(1:pad_len));
        suffix = flipud(signal(end-pad_len+1:end));
    
        % Extend signal 
        extended_sig = [prefix; signal; suffix];
    
        % Filter extended signal 
        temp_filtered = filtfilt(b, a, extended_sig);
    
        % Remove padding 
        ecg_filtered = temp_filtered(pad_len+1 : end-pad_len);
    end
    
    % Replace original ECG with filtered version
    ecg = ecg_filtered;
   
    %% Detecting the peaks based on filename categories
    if ismember(sheetName, exceptionONEG)
        % Uses the S-first detector (for P38, P55, P15)
        [R_idx, Q_idx, S_idx, P_idx, T_idx] = detectECGEXCPSG(ecg, Fs_sw);
        
    elseif ismember(sheetName, exceptionTWOG)
        % Uses the specialized Sharpness/Width detector (for P67)
        [R_idx, Q_idx, S_idx, P_idx, T_idx] = detectECGP67G(ecg, Fs_sw);
        
    else
        % Uses the standard peak detector for all other signals
        [R_idx, Q_idx, S_idx, P_idx, T_idx] = detectECGpeaks(ecg, Fs_sw);
    end
         
    %% Calculating Metrics
    [RR_vec, HR_vec, QTcF_vec, QRS_vec, PR_vec] = ...
        calculatePhysioMetrics(R_idx, Q_idx, S_idx, P_idx, T_idx, t, Fs_sw);

    %% Plotting the detected peaks
    validP = ~isnan(P_idx);
    validT = ~isnan(T_idx);

    figure('Name', croppedFiles(i).name);
    plot(t, ecg); hold on;
    plot(t(R_idx), ecg(R_idx), 'ro', 'MarkerSize', 4);
    plot(t(Q_idx), ecg(Q_idx), 'go', 'MarkerSize', 4);
    plot(t(S_idx), ecg(S_idx), 'mo', 'MarkerSize', 4);
    if any(validP), plot(t(P_idx(validP)), ecg(P_idx(validP)), 'co', 'MarkerSize', 4); end
    if any(validT), plot(t(T_idx(validT)), ecg(T_idx(validT)), 'yo', 'MarkerSize', 4); end

    title(['Marked Important Peaks of: ', strrep(croppedFiles(i).name, '_', '\_')]);
    xlabel('Time (s)'); ylabel('ECG (mV)');
    legend('ECG', 'R','Q', 'S','P', 'T');
    grid on;

     
    %% Excel Sheet with Metrics as columns (aligned by NaN)
     maxLen = max([length(RR_vec), length(HR_vec), length(PR_vec), length(QRS_vec), length(QTcF_vec)]);     % Finds the longest vector among metrics
     RR_vec(end+1:maxLen)   = NaN; % Pad with NaN values to match maxLen so columns align
     HR_vec(end+1:maxLen)   = NaN;
     PR_vec(end+1:maxLen)   = NaN;
     QRS_vec(end+1:maxLen)  = NaN;
     QTcF_vec(end+1:maxLen) = NaN;

     % Create table 
     TB = table(RR_vec, HR_vec, PR_vec, QRS_vec, QTcF_vec, ...
     'VariableNames', {'RR','HR','PR','QRS','QTcF'});

      % Export the table to excel with sheets named after each file
      writetable(TB, filename, 'Sheet', sheetName, 'WriteMode', 'overwritesheet');
   
    %% Calculate Median per Metric for each specific signal 
    mRR = median(RR_vec, 'omitnan');
    mHR = median(HR_vec, 'omitnan');
    mPR = median(PR_vec, 'omitnan');
    mQRS = median(QRS_vec, 'omitnan');
    mQTcF = median(QTcF_vec, 'omitnan');

    % Store these in our arrays for the separate excel file 
    medRRG(i) = mRR;
    medHRG(i) = mHR;
    medPRG(i) = mPR;
    medQRSG(i) = mQRS;
    medQTcFG(i) = mQTcF;

  %% Calculate Variance per Metric for each specific signal
    vRR = var(RR_vec, 'omitnan');
    vHR = var(HR_vec, 'omitnan');
    vPR = var(PR_vec, 'omitnan');
    vQRS = var(QRS_vec, 'omitnan');
    vQTcF = var(QTcF_vec, 'omitnan');

    % Store these in our arrays for the separate excel file 
    varRRG(i) = vRR;
    varHRG(i) = vHR;
    varPRG(i) = vPR;
    varQRSG(i) = vQRS;
    varQTcFG(i) = vQTcF;

    %% Statistical Analysis
    average(i) = mean(ecg);
    maximum(i) = max(ecg);
    minimum(i) = min(ecg);
    standarddev(i) = std(ecg);

    %% Frequency-domain analysis
    F = fft(ecg);
    Fshift = fftshift(F);
    % Correct frequency axis for the length of signal
    f = (-N_sw/2 : N_sw/2-1) * (Fs_sw / N_sw);
    mag = abs(Fshift);

    magdB = 20 * log10(mag / max(mag));
    idx = magdB >= -3;
    bw3dB(i) = max(f(idx)) - min(f(idx));
    

end


%% Creating Excel Sheet 2  
MasterMedianTable1 = table(fileID, medRRG, medHRG, medPRG, medQRSG, medQTcFG, ...
    'VariableNames', {'Signal_ID', 'Median_RR', 'Median_HR', 'Median_PR', 'Median_QRS', 'Median_QTcF'});

% Save this as second excel file
writetable(MasterMedianTable1, summaryfilename);

%% Creating Excel Sheet 4  
% Creates a table where each row is a different signal
MasterVariancesTable = table(fileID, varRRG, varHRG, varPRG, varQRSG, varQTcFG, ...
    'VariableNames', {'Signal_ID', 'Variance_RR', 'Variance_HR', 'Variance_PR', 'Variance_QRS', 'Variance_QTcF'});
writetable(MasterVariancesTable, summaryfilename2);
%% Creating Excel Sheet 3 with Final Results
fileIDCells = cellstr(fileID);

% Extract Participant IDs (e.g., 'P15') by taking the characters before the first underscore
participantIDs = cellfun(@(x) x(1:find(x=='_',1)-1), fileIDCells, 'UniformOutput', false);

% Create a Table with Signal Means and IDs 
TempTable = table(participantIDs, medRRG, medHRG, medPRG, medQRSG, medQTcFG, ...
    'VariableNames', {'Participant', 'RR', 'HR', 'PR', 'QRS', 'QTcF'});
TempTable2 = table(participantIDs, varRRG, varHRG, varPRG, varQRSG, varQTcFG, ...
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
ParticipantStats2.GroupCount = []; % Remove the count column if not needed

% Save as an the final excel file 
finalFilename = 'GoogleWatchParticipantMediansF.xlsx';  
writetable(ParticipantStats, finalFilename);

finalFilename2 = 'GoogleWatchParticipantMediansF2.xlsx';
writetable(ParticipantStats2, finalFilename2);

%% Running Paired T-tests

google = readtable('AppleWatchParticipantMediansF.xlsx');
google = readtable('SamsungWatchParticipantMediansF.xlsx');
google = readtable('GoogleWatchParticipantMediansF.xlsx');

% Run paired tests
runPairedTTests(google, google, 'Apple', 'Samsung');
runPairedTTests(google, google, 'Apple', 'Google');
runPairedTTests(google, google, 'Google', 'Samsung');

%% Running Independent T-tests

% Load tables
google = readtable('GoogleWatchParticipantMediansF.xlsx');
medical = readtable('MedicalDatahMetricsMediansF.xlsx');

% Run test
runIndependentTTests(google, medical, 'Google');
