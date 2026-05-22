function [R_idx, Q_idx, S_idx, P_idx, T_idx] = detectECGEXCPS(ecg, fs)
ecg = ecg(:);
N   = length(ecg);

%% 1. Enhanced Filtering
% Bandpass to isolate QRS spikes + Moving average to smooth P55 noise
[b, a] = butter(2, [5 25]/(fs/2), 'bandpass');
ecg_filt = filtfilt(b, a, ecg);
ecg_filt = smoothdata(ecg_filt, 'movmean', round(0.01*fs)); 

%% 2. Detect R peaks (Anchor)
minDist = round(0.45 * fs);
thresh_R = 0.35 * max(abs(ecg_filt)); 
[~, R_locs] = findpeaks(abs(ecg_filt), 'MinPeakDistance', minDist, 'MinPeakHeight', thresh_R);

R_idx = zeros(size(R_locs));
for k = 1:numel(R_locs)
    % Look in original signal for the absolute sharpest peak near filtered detection
    i1 = max(R_locs(k) - round(0.04*fs), 1);
    i2 = min(R_locs(k) + round(0.04*fs), N);
    [~, loc] = max(ecg(i1:i2));
    R_idx(k) = i1 + loc - 1;
end

%% 3. Detect Q & S 
Q_idx = NaN(size(R_idx));
S_idx = NaN(size(R_idx));
for k = 1:numel(R_idx)
    % Q: The dip immediately before R (max 70ms)
    q_start = max(R_idx(k) - round(0.07 * fs), 1);
    [~, q_loc] = min(ecg(q_start:R_idx(k)));
    Q_idx(k) = q_start + q_loc - 1;
    
    % S: The dip immediately after R (max 70ms)
    s_end = min(R_idx(k) + round(0.07 * fs), N);
    [~, s_loc] = min(ecg(R_idx(k):s_end));
    S_idx(k) = R_idx(k) + s_loc - 1;
end

%% 4. Detect P peaks (before Q)
P_idx = NaN(size(R_idx));
for k = 1:numel(R_idx)
    if isnan(Q_idx(k)), continue; end
    
    % SEARCH WINDOW: Ends exactly at Q_idx to prevent overlap.
    % Search from 220ms before Q to 20ms before Q.
    p_end   = max(Q_idx(k) - round(0.02 * fs), 1);
    p_start = max(p_end - round(0.20 * fs), 1);
    
    if p_end > p_start
        segment_p = ecg(p_start:p_end);
        % Pick the single tallest maxima (Global Max)
        [~, p_loc] = max(segment_p);
        P_idx(k) = p_start + p_loc - 1;
    end
end

%% 5. Detect T peaks (after S)
T_idx = NaN(size(R_idx));
for k = 1:numel(R_idx)
    if isnan(S_idx(k)), continue; end
    t_start = min(S_idx(k) + round(0.10 * fs), N);
    t_end   = min(S_idx(k) + round(0.45 * fs), N);
    if t_end > t_start
        [~, t_loc] = max(ecg(t_start:t_end));
        T_idx(k) = t_start + t_loc - 1;
    end
end

%% 6. Clean and Trim
valid = ~isnan(R_idx) & ~isnan(P_idx) & ~isnan(Q_idx) & ~isnan(T_idx);
R_idx = R_idx(valid); Q_idx = Q_idx(valid); S_idx = S_idx(valid);
P_idx = P_idx(valid); T_idx = T_idx(valid);

if numel(R_idx) > 2
    R_idx = R_idx(2:end-1); Q_idx = Q_idx(2:end-1); S_idx = S_idx(2:end-1);
    P_idx = P_idx(2:end-1); T_idx = T_idx(2:end-1);
end
end