clc
clear

%% Analysis on Medical Grade Signals
clearvars
close all
clc

%% Path Management
% Define the paths
projectPath = 'C:\Users\Juliette\OneDrive\Documents\Electrical Engineering\Year 3 Semester 1\Team Project';
dataPath = fullfile(projectPath, 'records 500Hz');

% Add both to the MATLAB path so functions and data are always visible
addpath(projectPath);
addpath(dataPath);

% Set the current directory to data location
cd(dataPath);

% List of all files ending with '_hr.dat'
files = dir(fullfile(dataPath, '*_hr.dat'));
numFiles = length(files);

%% Initialisation
duration = 10;  % seconds
Fs = 500;

filename = 'MedicalDataMetrics.xlsx'; 
fullOutputPath = fullfile(projectPath, filename); % Saved it in "Team Project" folder
fileIDM = strings(numFiles, 1); % Pre-allocate for Medical Signal IDs

% Average Metric per signal table initialisation
medRRM = zeros(numFiles, 1);
medHRM = zeros(numFiles, 1);
medPRM = zeros(numFiles, 1);
medQRSM = zeros(numFiles, 1);
medQTcFM = zeros(numFiles, 1);
summaryfilename = 'MedicalDatahMetricsMediansF.xlsx';

%% Processing Loop
for k = 1:length(files)
    % Extract the record name without extension
    [~, record, ~] = fileparts(files(k).name);
    fileIDM(k) = string(record); % Store each record name as a string

    % Read ECG signal
    [signal, Fs, tm] = rdsamp(record, 1, duration*Fs);
    lead1 = signal(:,1);

    %% Detecting peaks
    [R_idx, Q_idx, S_idx, P_idx, T_idx] = detectECGpeaks(lead1, Fs);

    %% Calculating Metrics
    [RR_vec, HR_vec, QTcF_vec, QRS_vec, PR_vec] = ...
        calculatePhysioMetrics(R_idx, Q_idx, S_idx, P_idx, T_idx, tm, Fs);

    %% Plotting marked peaks
    validP = ~isnan(P_idx);
    validT = ~isnan(T_idx);

    figure, plot(tm, lead1)
    hold on
    plot(tm(R_idx), lead1(R_idx), 'ro')
    plot(tm(Q_idx), lead1(Q_idx), 'go')
    plot(tm(S_idx), lead1(S_idx), 'mo')
    plot(tm(P_idx(validP)), lead1(P_idx(validP)), 'co')
    plot(tm(T_idx(validT)), lead1(T_idx(validT)), 'yo')

    title("Marked Important Peaks of - " + record)
    xlabel('Time (s)')
    ylabel('ECG (mV)')
    legend('ECG','R','Q','S','P','T')
    grid on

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
    writetable(TB, filename, 'Sheet', record, 'WriteMode', 'overwritesheet');

    %% Calculate Median per Metric for each specific signal for Final excel sheet
    mRR = median(RR_vec, 'omitnan');
    mHR = median(HR_vec, 'omitnan');
    mPR = median(PR_vec, 'omitnan');
    mQRS = median(QRS_vec, 'omitnan');
    mQTcF = median(QTcF_vec, 'omitnan');

    % Store these in our arrays for the separate excel file 
    medRRM(k) = mRR;
    medHRM(k) = mHR;
    medPRM(k) = mPR;
    medQRSM(k) = mQRS;
    medQTcFM(k) = mQTcF;


    %% Statistical Analysis
    avg(k) = mean(lead1); % Finding the mean value of the ecg
    maxi(k) = max(lead1);  % Finding the maximum value of the ecg
    mini(k) = min(lead1);  % Finding the minimum value of the ecg
    stdev(k) = std(lead1);     % Finding the standard deviation value of the ecg
    twostdev(k) = 2 * stdev(k); % Finding the two standard deviation value of the ecg

    %% Frequency-domain analysis
    N = length(lead1);

    F = fft(lead1); % Fast fourier transform of the ecg
    Fshift = fftshift(F);
    f = (-N/2: N/2-1)*(Fs/N);
    mag= abs(Fshift);

    %Determining Bandwidth 
    magdB = 20*log10( mag/ max(mag));   % Normalize and convert to dB

    idx = magdB >= -3;                  % −3 dB threshold

    bw3dB(k) = max(f(idx)) - min(f(idx));

    % %% Plot ECG
    % figure;
    % plot(tm, lead1);
    % xlabel('Time (s)');
    % ylabel('Amplitude (mV)');
    % title(['ECG Signal – ', record]);
    % grid on;
end

  % Creating Statistical Analysis table
  MedStats = table({files.name}', avg', maxi', mini', stdev', twostdev',bw3dB', ...
 'VariableNames', {'Sample','Mean','Max','Min','Std1','Std2', 'Bandwidth'});

 disp(MedStats)

 avgmeanM = mean(avg);
 avgmaxM = mean(maxi);
 avgminM = mean(mini);
 avgstdM = mean(stdev);
 avgstdtwoM = mean(twostdev);
 avgbdw = mean(bw3dB);

  %Average Stats
 fprintf('\nAverage Statistics Across All Medical Grade ECG Recordings:\n');
 fprintf('---------------------------------------------\n');
 fprintf('Mean value        : %.4f\n', avgmeanM);
 fprintf('Maximum value     : %.4f\n', avgmaxM);
 fprintf('Minimum value     : %.4f\n', avgminM);
 fprintf('Std deviation     : %.4f\n', avgstdM);
 fprintf('2× Std deviation  : %.4f\n', avgstdtwoM);
 fprintf('Bandwidth         : %.4f\n', avgbdw);

%% Creating Excel Sheet 2  
MasterMedianTable3 = table(fileIDM, medRRM, medHRM, medPRM, medQRSM, medQTcFM, ...
    'VariableNames', {'Signal_ID', 'RR', 'HR', 'PR', 'QRS', 'QTcF'});

% Save the final excel file
writetable(MasterMedianTable3, summaryfilename);

