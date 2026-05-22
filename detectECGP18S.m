function [R_idx, Q_idx, S_idx, P_idx, T_idx] = detectECGP18S(ecg, fs)
ecg = ecg(:);
N   = length(ecg);

%% 1. Detect S peaks (The Anchor)
ecg_inv = -ecg;
minDist = round(0.45 * fs); % Increased to prevent double-detections
[~, S_locs] = findpeaks(ecg_inv, 'MinPeakDistance', minDist, 'MinPeakProminence', 0.15);

S_idx = zeros(size(S_locs));
for k = 1:numel(S_locs)
    i1 = max(S_locs(k) - round(0.02*fs), 1);
    i2 = min(S_locs(k) + round(0.02*fs), N);
    [~, loc] = min(ecg(i1:i2));
    S_idx(k) = i1 + loc - 1;
end
S_idx = unique(S_idx);

%% 2. Detect R peaks (Refined accuracy)
rWinFar = round(0.14 * fs); 
R_idx = NaN(size(S_idx));
for k = 1:numel(S_idx)
    i1 = max(S_idx(k) - rWinFar, 1);
    i2 = max(S_idx(k) - round(0.01*fs), i1+1);
    segment = ecg(i1:i2);
    
    % Find the global max in this window first
    [~, max_loc] = max(segment);
    R_idx(k) = i1 + max_loc - 1;
    
    % Refine: check 5 samples around it to ensure we are at the absolute tip
    ref_i1 = max(R_idx(k)-5, 1);
    ref_i2 = min(R_idx(k)+5, N);
    [~, fine_loc] = max(ecg(ref_i1:ref_i2));
    R_idx(k) = ref_i1 + fine_loc - 1;
end

%% 3. Detect Q peaks (Min before R)
Q_idx = NaN(size(S_idx));
for k = 1:numel(S_idx)
    if isnan(R_idx(k)), continue; end
    q_start = max(R_idx(k) - round(0.07 * fs), 1);
    q_end   = R_idx(k);
    [~, q_loc] = min(ecg(q_start:q_end));
    Q_idx(k) = q_start + q_loc - 1;
end

%% 4. Detect P peaks (Global Maxima before Q)
% Findpeaks not used here, to detect the biggest hump, not a notch.
P_idx = NaN(size(S_idx));
for k = 1:numel(S_idx)
    if isnan(Q_idx(k)), continue; end
    % Window: 40ms to 200ms before Q
    p_start = max(Q_idx(k) - round(0.22 * fs), 1);
    p_end   = max(Q_idx(k) - round(0.04 * fs), p_start + 1);
    
    segment_p = ecg(p_start:p_end);
    if ~isempty(segment_p)
        [~, p_loc] = max(segment_p); % Pick the single highest point
        P_idx(k) = p_start + p_loc - 1;
    end
end

%% 5. Detect T peaks (Standard Max after S)
T_idx = NaN(size(S_idx));
for k = 1:numel(S_idx)
    t_start = min(S_idx(k) + round(0.10 * fs), N);
    t_end   = min(S_idx(k) + round(0.42 * fs), N);
    if t_end > t_start
        [~, loc] = max(ecg(t_start:t_end));
        T_idx(k) = t_start + loc - 1;
    end
end

%% 6. Clean Edge Beats and Validate P-R relationship
valid = ~isnan(R_idx) & ~isnan(P_idx) & ~isnan(Q_idx);
R_idx = R_idx(valid); Q_idx = Q_idx(valid); S_idx = S_idx(valid);
P_idx = P_idx(valid); T_idx = T_idx(valid);

if numel(R_idx) > 2
    R_idx = R_idx(2:end-1); Q_idx = Q_idx(2:end-1); S_idx = S_idx(2:end-1);
    P_idx = P_idx(2:end-1); T_idx = T_idx(2:end-1);
end
end