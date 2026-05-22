function [R_idx, Q_idx, S_idx, P_idx, T_idx] = detectECGEXCPA(ecg, fs)
% Strategy:
%   1. Find all large negative troughs → S peaks
%   2. For each S, find R (sharp max CLOSE before S, ~30–80 ms)
%   3. From R, find Q (min between R and S)
%   4. From R, find P (max in pre-R window, anchored to correct R)
%   5. From S, find T (max in post-S window)

ecg = ecg(:);
N   = length(ecg);

%% 1. Detect S peaks
ecg_inv  = -ecg;
minDist  = round(0.4 * fs);

thresh_S = mean(ecg_inv) + 0.5 * std(ecg_inv);

[~, S_locs] = findpeaks(ecg_inv, ...
    'MinPeakHeight',   thresh_S, ...
    'MinPeakDistance', minDist);

% Refine each S to true local minimum in ±20 ms window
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
rWinFar  = round(0.12 * fs);   % Look back 120ms from S
R_idx = NaN(size(S_idx));

for k = 1:numel(S_idx)
    i1 = max(S_idx(k) - rWinFar, 1);
    i2 = max(S_idx(k) - round(0.01*fs), i1+1); % Stop 10ms before S
    
    segment = ecg(i1:i2);
    
    % Find all local maxima in the window
    [pks, locs] = findpeaks(segment);
    
    if ~isempty(locs)
        % For P38: need the peak CLOSEST to S (the end of segment)
        % For P15: need the HIGHEST peak in the window
        
        % Calculate distance from end of segment (closeness to S)
        distFromS = length(segment) - locs; 
        
        % Score: combines Height and Closeness.
        % Prioritise peaks that are both high and near the S-wave.
        [~, bestIdx] = max(pks ./ (distFromS + 1)); 
        
        R_idx(k) = i1 + locs(bestIdx) - 1;
    else
        % Absolute fallback: Global max in window
        [~, loc] = max(segment);
        R_idx(k) = i1 + loc - 1;
    end
end

%% 3. Detect Q peaks (min BEFORE R, not between R and S) 
% Q is the dip just before R (between P and R)
qWinFar  = round(0.10 * fs);   % look up to 100 ms before R
qWinNear = round(0.01 * fs);   % stop 10 ms before R

Q_idx = NaN(size(S_idx));
for k = 1:numel(S_idx)
    if isnan(R_idx(k)), continue; end
    i1 = max(R_idx(k) - qWinFar,  1);
    i2 = max(R_idx(k) - qWinNear, i1+1);
    if i2 <= i1, continue; end
    [~, loc] = min(ecg(i1:i2));
    Q_idx(k) = i1 + loc - 1;
end
%% 4. Detect P peaks (max in pre-R window) 
pWinFar  = round(0.30 * fs);   % up to 300 ms before R
pWinNear = round(0.08 * fs);   % but at least 80 ms before R

P_idx = NaN(size(S_idx));
for k = 1:numel(S_idx)
    if isnan(R_idx(k)), continue; end
    i1 = max(R_idx(k) - pWinFar,  1);
    i2 = max(R_idx(k) - pWinNear, i1+1);
    if i2 <= i1, continue; end
    [~, loc] = max(ecg(i1:i2));
    P_idx(k) = i1 + loc - 1;
end

%% 5. Detect T peaks (max after S)
tWinStart = round(0.10 * fs);
tWinEnd   = round(0.45 * fs);

T_idx = NaN(size(S_idx));
for k = 1:numel(S_idx)
    i1 = min(S_idx(k) + tWinStart, N);
    i2 = min(S_idx(k) + tWinEnd,   N);
    if i2 <= i1, continue; end
    [~, loc] = max(ecg(i1:i2));
    T_idx(k) = i1 + loc - 1;
end

%% 6. Drop the first beat (edge effects)
if numel(R_idx) > 2
    R_idx = R_idx(2:end-1);
    Q_idx = Q_idx(2:end-1);
    S_idx = S_idx(2:end-1);
    P_idx = P_idx(2:end-1);
    T_idx = T_idx(2:end-1);
end
end