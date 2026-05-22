function [R_idx, Q_idx, S_idx, P_idx, T_idx] = detectECGEXCPSG(ecg, fs)
ecg = ecg(:);
N   = length(ecg);

%% 1. Detect S peaks (Refined for Samsung Watch Noise) 
ecg_inv  = -ecg;
minDist  = round(0.45 * fs); % Increased slightly to prevent double-counting beats
% Increase threshold from 0.5 to 0.8 to ignore small baseline noise troughs
thresh_S = mean(ecg_inv) + 0.8 * std(ecg_inv); 

[~, S_locs] = findpeaks(ecg_inv, ...
    'MinPeakHeight',   thresh_S, ...
    'MinPeakDistance', minDist, ...
    'MinPeakProminence', 0.05); % Added prominence to filter out jagged noise

refineWin = round(0.02 * fs);
S_idx = zeros(size(S_locs));
for k = 1:numel(S_locs)
    i1 = max(S_locs(k) - refineWin, 1);
    i2 = min(S_locs(k) + refineWin, N);
    [~, loc] = min(ecg(i1:i2));
    S_idx(k) = i1 + loc - 1;
end
S_idx = unique(S_idx);

%% 2. Detect R peaks
rWinFar  = round(0.12 * fs);   
R_idx = NaN(size(S_idx));
for k = 1:numel(S_idx)
    i1 = max(S_idx(k) - rWinFar, 1);
    i2 = max(S_idx(k) - round(0.01*fs), i1+1);
    segment = ecg(i1:i2);
    [~, peak_locs] = findpeaks(segment, 'MinPeakProminence', 0.02);
    if ~isempty(peak_locs)
        distFromS = length(segment) - peak_locs; 
        [~, bestIdx] = max(segment(peak_locs) ./ (distFromS + 1)); 
        R_idx(k) = i1 + peak_locs(bestIdx) - 1;
    else
        [~, loc] = max(segment);
        R_idx(k) = i1 + loc - 1;
    end
end

%% 3. Detect Q peaks
qWinFar  = round(0.08 * fs);   
qWinNear = round(0.01 * fs);   
Q_idx = NaN(size(S_idx));
for k = 1:numel(S_idx)
    if isnan(R_idx(k)), continue; end
    i1 = max(R_idx(k) - qWinFar,  1);
    i2 = max(R_idx(k) - qWinNear, i1+1);
    if i2 <= i1, continue; end
    [~, loc] = min(ecg(i1:i2));
    Q_idx(k) = i1 + loc - 1;
end

%% 4. Detect P peaks  
pWinFar  = round(0.20 * fs);   
pWinNear = round(0.04 * fs);   
P_idx = NaN(size(S_idx));

for k = 1:numel(S_idx)
    if isnan(R_idx(k)), continue; end
    
    % Define window indices
    i1 = max(R_idx(k) - pWinFar,  1);
    i2 = max(R_idx(k) - pWinNear, i1); % Ensure i2 isn't less than i1
    
    % Only run findpeaks if the segment is valid
    if i2 > i1
        segment = ecg(i1:i2);
        
        % Ensure the segment isn't just a single point or empty
        if length(segment) > 3
            [~, p_locs] = findpeaks(segment, 'MinPeakProminence', 0.01);
            
            if ~isempty(p_locs)
                % Pick the peak closest to the QRS (last one in window)
                P_idx(k) = i1 + p_locs(end) - 1; 
            else
                % Else: Global max in window
                [~, loc] = max(segment);
                P_idx(k) = i1 + loc - 1;
            end
        else
            % Fallback for very short segments
            [~, loc] = max(segment);
            P_idx(k) = i1 + loc - 1;
        end
    end
end
%%  5. Detect T peaks 
tWinStart = round(0.12 * fs);
tWinEnd   = round(0.45 * fs);
T_idx = NaN(size(S_idx));
for k = 1:numel(S_idx)
    i1 = min(S_idx(k) + tWinStart, N);
    i2 = min(S_idx(k) + tWinEnd,   N);
    if i2 <= i1, continue; end
    [~, loc] = max(ecg(i1:i2));
    T_idx(k) = i1 + loc - 1;
end

%% 6. Drop Edge Beats
if numel(R_idx) > 2
    R_idx = R_idx(2:end-1);
    Q_idx = Q_idx(2:end-1);
    S_idx = S_idx(2:end-1);
    P_idx = P_idx(2:end-1);
    T_idx = T_idx(2:end-1);
end
end