clc
clear
close all
%% Analysis on Signals Obtained from the Apple Watch

% Folder with 10-second CSVs
folderPath = 'C:\Users\Juliette\OneDrive\Documents\Electrical Engineering\Year 3 Semester 1\Team Project\Readings\Apple Watch Readings\Apple All (Good) Recordings\10 second CSV 512 Hz';
files = dir(fullfile(folderPath, '*.csv')); %Lists all csv files in the folder specified above

%% Define the list of filenames that need exception detectors 
exceptionONEA = {'P55_1_A_20_M_cropped', 'P55_2_A_20_M_cropped', 'P55_3_A_20_M_cropped', ...
                  'P38_1_A_20_F_cropped', 'P18_3_A_18_F_cropped','P60_2_A_47_M_cropped'};
exceptionTWOA = {'P67_1_A_20_Fn_cropped', 'P67_2_A_20_Fn_cropped', 'P67_3_A_20_Fn_cropped'};
exceptionTHREEA = { 'P38_2_A_20_F_cropped', 'P38_3_A_20_F_cropped'};
exceptionFOURA = {'P15_1_A_22_Mn_cropped', 'P15_2_A_22_Mn_cropped', 'P15_3_A_22_Mn_cropped'};

%% Initialisation
fileID = strings(length(files),1); %File names without '.csv'
filename = 'AppleWatchMetrics.xlsx'; %Create tables in excel
fs = 512; % Standardised sampling frequency
numFiles = length(files);

% Median Metric per signal table initialisation
medRR = zeros(numFiles, 1);
medHR = zeros(numFiles, 1);
medPR = zeros(numFiles, 1);
medQRS = zeros(numFiles, 1);
medQTcF = zeros(numFiles, 1);
summaryfilename = 'AppleWatchMetricsMedians1.xlsx';

% Variance per signal table initialisation
varRR = zeros(numFiles, 1);
varHR = zeros(numFiles, 1);
varPR = zeros(numFiles, 1);
varQRS = zeros(numFiles, 1);
varQTcF = zeros(numFiles, 1);
summaryfilename2 = 'AppleWatchMetricsVariance1.xlsx';
%% Looping through files
for k = 1:numFiles

    fullPath = fullfile(folderPath, files(k).name);
    [~, sheetName, ~] = fileparts(files(k).name); % Extracts the file name (without extension) to be used as the excel sheet name
    fileID(k) = sheetName; % Store the sheet name in the fileID array

    % Reading already processed CSV
    T = readtable(fullPath);

    t = T.Time_s; %Extract the time column from csv table
    ecg = T.ECG_mV; %Extract the ECG amplitude column (in mV) from the csv table
    N = length(ecg); %total number of samples in signal

    
    %% 4th Order Butterworth Bandpass WITH EDGE-PADDING (0.5 - 40 Hz)
    
    lowCut = 0.5;
    highCut = 40;
    
    [b, a] = butter(4, [lowCut, highCut]/(fs/2), 'bandpass');
    
    % Define padding length (1 second)
    pad_len = fs;
    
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
    if ismember(sheetName, exceptionONEA)
        % Uses the R-first detector (for P38, P55, P60_2 & P18)
        [R_idx, Q_idx, S_idx, P_idx, T_idx] = detectECGEXCPS(ecg, fs);  
    elseif ismember(sheetName, exceptionTWOA)
        % Uses the specialized Sharpness/Width detector (for P67)
        [R_idx, Q_idx, S_idx, P_idx, T_idx] = detectECGP67S(ecg, fs); 
    elseif ismember(sheetName, exceptionTHREEA)
        % Uses the specialized detector (for P38 2 and 3)
        [R_idx, Q_idx, S_idx, P_idx, T_idx] = detectECGEXCPA(ecg, fs);
    elseif ismember(sheetName, exceptionFOURA)
         % Uses the detector (for P15)
        [R_idx, Q_idx, S_idx, P_idx, T_idx] = detectECGP15S(ecg, fs); 
    else
        % Uses the standard peak detector for all other signals
        [R_idx, Q_idx, S_idx, P_idx, T_idx] = detectECGpeaks(ecg, fs);
    end

    %% Calculating Metrics
    [RR_vec, HR_vec, QTcF_vec, QRS_vec, PR_vec] = ...
        calculatePhysioMetrics(R_idx, Q_idx, S_idx, P_idx, T_idx, t, fs);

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

    %% Calculate Median per Metric for each specific signal for Excel Sheet 2
    mRR = median(RR_vec, 'omitnan');
    mHR = median(HR_vec, 'omitnan');
    mPR = median(PR_vec, 'omitnan');
    mQRS = median(QRS_vec, 'omitnan');
    mQTcF = mean(QTcF_vec, 'omitnan');

    % Store these in our arrays for the separate excel file 
    medRR(k) = mRR;
    medHR(k) = mHR;
    medPR(k) = mPR;
    medQRS(k) = mQRS;
    medQTcF(k) = mQTcF;

      %% Calculate Variance per Metric for each specific signal for Excel Sheet 4
    vRR = var(RR_vec, 'omitnan');
    vHR = var(HR_vec, 'omitnan');
    vPR = var(PR_vec, 'omitnan');
    vQRS = var(QRS_vec, 'omitnan');
    vQTcF = var(QTcF_vec, 'omitnan');

    % Store these in our arrays for the separate excel file 
    varRR(k) = vRR;
    varHR(k) = vHR;
    varPR(k) = vPR;
    varQRS(k) = vQRS;
    varQTcF(k) = vQTcF;

    %% Plot Detected Peaks
    validP = ~isnan(P_idx); % Creating a logical mask for P-peaks that are not NaN
    validT = ~isnan(T_idx); % Creating a logical mask for T-peaks that are not NaN

    figure
    plot(t, ecg)
    hold on

    plot(t(R_idx), ecg(R_idx), 'ro') % Plotting R-peaks as red circles
    plot(t(Q_idx), ecg(Q_idx), 'go') % Plotting Q-points as green circles
    plot(t(S_idx), ecg(S_idx), 'mo') % Plotting S-points as magenta circles
    plot(t(P_idx(validP)), ecg(P_idx(validP)), 'co') %Plotting valid P-waves as cyan circles
    plot(t(T_idx(validT)), ecg(T_idx(validT)), 'yo') %Plotting valid T-waves as yellow circles

    title("Marked Important Peaks - " + sheetName)
    xlabel('Time (s)')
    ylabel('ECG (mV)')
    legend('ECG','R','Q','S','P','T')
    grid on

     %% Frequency-domain analysis
    F = fft(ecg); % Fast fourier transform of the ecg
    Fshift = fftshift(F); % Shift zero-frequency component to the center of the spectrum
    f = linspace(-fs/2, fs/2, N); % Create a frequency vector for the x-axis
    mag= abs(Fshift); % Calculate the magnitude of the shifted spectrum

    % Determining Bandwidth 
    magdB = 20*log10( mag/ max(mag));   % Normalize and convert to dB
    idx = magdB >= -3;                  % −3 dB threshold
    bw3dB(k) = max(f(idx)) - min(f(idx)); % Calculate the frequency bandwidth at the -3dB threshold
    
    %Plotting FFT
    figure
    plot(f, mag)
    xlabel('Frequency (Hz)')
    xlim([-100 100]);
    ylabel('Magnitude')
    title(['ECG FFT – ', files(k).name])
    grid on

    %% Statistical Analysis
    average(k) = mean(ecg); % Finding the mean value of the ecg
    maximum(k) = max(ecg);  % Finding the maximum value of the ecg
    minimum(k) = min(ecg);  % Finding the minimum value of the ecg
    standarddev(k) = std(ecg);     % Finding the standard deviation value of the ecg
    twostandarddev(k) = 2 * standarddev(k); % Finding the two standard deviation value of the ecg

end

avgmean = mean(average); % Compute the average mean across all files
avgmax = mean(maximum); % Compute the average maximum across all files
avgmin = mean(minimum); % Compute the average minimum across all files
avgstd = mean(standarddev); % Compute the average standard deviation across all files
avgstdtwo = mean(twostandarddev); % Compute the average of 2x standard deviations across all files
avgbw = mean(bw3dB); % Compute the average bandwidth across all files

% Summary table with statistics of signals
ECGStats = table({files.name}', average', maximum', minimum', standarddev', twostandarddev', bw3dB', ...
    'VariableNames', {'Sample','Mean','Max','Min','Std1','Std2','Bandwidth'});

disp(ECGStats)

 %Average statistics of the signals
 fprintf('\nAverage Statistics Across All ECG Recordings:\n');
 fprintf('---------------------------------------------\n');
 fprintf('Mean value        : %.4f\n', avgmean);
 fprintf('Maximum value     : %.4f\n', avgmax);
 fprintf('Minimum value     : %.4f\n', avgmin);
 fprintf('Std deviation     : %.4f\n', avgstd);
 fprintf('2× Std deviation  : %.4f\n', avgstdtwo);
 fprintf('Bandwidth (Hz)    : %.4f\n', avgbw);

%% Creating Excel Sheet 2  
% This creates a table where each row is a different signal
MasterMediansTable = table(fileID, medRR, medHR, medPR, medQRS, medQTcF, ...
    'VariableNames', {'Signal_ID', 'Median_RR', 'Median_HR', 'Median_PR', 'Median_QRS', 'Median_QTcF'});
writetable(MasterMediansTable, summaryfilename);

%% Creating Excel Sheet 4  
% This creates a table where each row is a different signal
MasterVariancesTable = table(fileID, varRR, varHR, varPR, varQRS, varQTcF, ...
    'VariableNames', {'Signal_ID', 'Variance_RR', 'Variance_HR', 'Variance_PR', 'Variance_QRS', 'Variance_QTcF'});
writetable(MasterVariancesTable, summaryfilename2);

%% Creating Excel Sheet 3 & 5 with Final Results
% Extract Participant IDs (e.g., 'P15') by taking the characters before the first underscore
participantIDs = cellfun(@(x) x(1:find(x=='_',1)-1), fileID, 'UniformOutput', false);

% Create a Table with Signal Medians and IDs 
TempTable = table(participantIDs, medRR, medHR, medPR, medQRS, medQTcF, ...
    'VariableNames', {'Participant', 'RR', 'HR', 'PR', 'QRS', 'QTcF'});
TempTable2 = table(participantIDs, varRR, varHR, varPR, varQRS, varQTcF, ...
    'VariableNames', {'Participant', 'RR', 'HR', 'PR', 'QRS', 'QTcF'});
% Group by Participant and calculate the median for each metric 
ParticipantStats = groupsummary(TempTable, 'Participant', 'median');
ParticipantStats2 = groupsummary(TempTable2, 'Participant', 'median');

% Clean up the Table Names 
ParticipantStats.Properties.VariableNames = ...
    strrep(ParticipantStats.Properties.VariableNames, 'median_', '');
ParticipantStats.GroupCount = []; % Remove the count column if not needed

ParticipantStats2.Properties.VariableNames = ...
    strrep(ParticipantStats2.Properties.VariableNames, 'median_', '');
ParticipantStats2.GroupCount = []; % Remove the count column if not needed


% Save as Excel file 
finalFilename = 'AppleWatchParticipantMediansF.xlsx';
writetable(ParticipantStats, finalFilename);

finalFilename2 = 'AppleWatchParticipantMediansF2.xlsx';
writetable(ParticipantStats2, finalFilename2);
% 
%% Running Paired T-tests (Median based)

%Load tables
apple = readtable('AppleWatchParticipantMediansF.xlsx');
samsung = readtable('SamsungWatchParticipantMediansF.xlsx');
google = readtable('GoogleWatchParticipantMediansF.xlsx');

% Run paired tests
runPairedTTests(apple, samsung, 'Apple', 'Samsung');
runPairedTTests(apple, google, 'Apple', 'Google');
runPairedTTests(google, samsung, 'Google', 'Samsung');

%% Running Independent T-tests (Median based)

% Load table
medical = readtable('MedicalDatahMetricsMediansF.xlsx');

% Run test
runIndependentTTests(apple, medical, 'Apple');
runIndependentTTests(samsung, medical, 'Samsung');
runIndependentTTests(google, medical, 'Google');

%% Running ANOVA test (Median based)

runANOVA(apple, samsung, google);

%% Running Paired T-tests (Variance based)

apple1 = readtable('AppleWatchParticipantMediansF2.xlsx');
samsung1 = readtable('SamsungWatchParticipantMediansF2.xlsx');
google1 = readtable('GoogleWatchParticipantMediansF2.xlsx');

% Run paired tests
runPairedTTests(apple1, samsung1, 'Apple', 'Samsung');
runPairedTTests(apple1, google1, 'Apple', 'Google');
runPairedTTests(google1, samsung1, 'Google', 'Samsung');


%% Running ANOVA test (Variance based)

runANOVA(apple1, samsung1, google1);
%% Running Box Plot Code

plotMetricBoxplots(apple, samsung, google, medical);

%% Running Gaussian Curve Plots

plotGaussian(apple, samsung, google, medical);