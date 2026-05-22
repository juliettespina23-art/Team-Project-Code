function [R_idx, Q_idx, S_idx, P_idx, T_idx] = detectECGpeaks(ecgcroppedmV, fs)
ecgcroppedmV = ecgcroppedmV(:);
N = length(ecgcroppedmV);

%% R peak detection
minDist = round(0.4 * fs); 

% ADAPTIVE THRESHOLD:
% Look for the 90th percentile of the signal height. 
% This ensures that if the peaks are small, the threshold drops to find them.
% If the peaks are large, the threshold rises to ignore noise.
base_thresh = prctile(ecgcroppedmV, 90); 
threshold = max(base_thresh, mean(ecgcroppedmV) + 0.2 * std(ecgcroppedmV));

% Use a low Prominence (0.02) to catch smaller R-peaks
[~, locs] = findpeaks(ecgcroppedmV, ...
    'MinPeakHeight',   threshold, ...
    'MinPeakDistance', minDist, ...
    'MinPeakProminence', 0.02); 

R_idx = zeros(size(locs));
searchBack = round(0.06 * fs);
for k = 1:numel(locs)
    idx_approx = locs(k);
    idx_start = max(idx_approx - searchBack, 1);
    searchWindow = ecgcroppedmV(idx_start:idx_approx);
    [~, idx_pk] = max(searchWindow);
    R_idx(k) = idx_start + idx_pk - 1;
end

%% Q peak detection
qWindow = round(0.04 * fs);
Q_idx = NaN(size(R_idx));
for k = 1:length(R_idx)
    q_start = max(R_idx(k) - qWindow, 1);
    q_end = R_idx(k);
    [~, q_local] = min(ecgcroppedmV(q_start:q_end));
    Q_idx(k) = q_start + q_local - 1;
end

%% S peak detection
sWindow = round(0.06 * fs);
S_idx = NaN(size(R_idx));
for k = 1:length(R_idx)
    s_start = R_idx(k);
    s_end = min(R_idx(k) + sWindow, N);
    [~, s_local] = min(ecgcroppedmV(s_start:s_end));
    S_idx(k) = s_start + s_local - 1;
end

%% P peak detection
% Narrowed window to prevent picking up the previous T-wave
pWindowFar = round(0.25 * fs);
pWindowNear = round(0.05 * fs);
P_idx = NaN(size(R_idx));
for k = 1:length(R_idx)
    p_start = max(Q_idx(k) - pWindowFar, 1);
    p_end = max(Q_idx(k) - pWindowNear, p_start + 1);
    
    if p_end > p_start
        segment_p = ecgcroppedmV(p_start:p_end);
        [~, p_local] = max(segment_p);
        P_idx(k) = p_start + p_local - 1;
    end
end

%% T peak detection
tWindowStart = round(0.12 * fs);
tWindowEnd   = round(0.40 * fs);
T_idx = NaN(size(R_idx));
for k = 1:length(R_idx)
    t_start = min(S_idx(k) + tWindowStart, N);
    t_end   = min(S_idx(k) + tWindowEnd, N);
    if t_end > t_start
        [~, t_local] = max(ecgcroppedmV(t_start:t_end));
        T_idx(k) = t_start + t_local - 1;
    end
end

%% Edge Trimming
if length(R_idx) > 2
    R_idx = R_idx(2:end-1);
    Q_idx = Q_idx(2:end-1);
    S_idx = S_idx(2:end-1);
    P_idx = P_idx(2:end-1);
    T_idx = T_idx(2:end-1);
end
end