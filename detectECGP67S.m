function [R_idx, Q_idx, S_idx, P_idx, T_idx] = detectECGP67S(ecg, fs)
ecg = ecg(:);
N   = length(ecg);

%% 1. Detect T peaks (The giant humps)
minDist  = round(0.4 * fs);
thresh_T = mean(ecg) + 0.5 * std(ecg);

% Standard T detection
[~, T_locs] = findpeaks(ecg, 'MinPeakHeight', thresh_T, 'MinPeakDistance', minDist, 'MinPeakProminence', 0.05);

T_idx = zeros(size(T_locs));
for k = 1:numel(T_locs)
    i1 = max(T_locs(k) - round(0.02*fs), 1);
    i2 = min(T_locs(k) + round(0.02*fs), N);
    [~, loc] = max(ecg(i1:i2));
    T_idx(k) = i1 + loc - 1;
end

%% 2. Detect R peaks (The sharp spike BEFORE the T-wave)
R_idx = NaN(size(T_idx));
for k = 1:numel(T_idx)
    r_start = max(T_idx(k) - round(0.35 * fs), 1);
    r_end   = max(T_idx(k) - round(0.10 * fs), r_start + 1);
    
    segment = ecg(r_start:r_end);
    
    % SAFETY CHECK for R-peak window
    if length(segment) >= 3
        [pks, locs] = findpeaks(segment, 'MinPeakProminence', 0.01);
        if ~isempty(locs)
            [~, bestIdx] = max(pks); 
            R_idx(k) = r_start + locs(bestIdx) - 1;
        else
            [~, loc] = max(segment);
            R_idx(k) = r_start + loc - 1;
        end
    elseif ~isempty(segment)
        [~, loc] = max(segment);
        R_idx(k) = r_start + loc - 1;
    end
end

%% 3. Detect S peaks (The lower narrow minima immediately AFTER R)
S_idx = NaN(size(R_idx));
for k = 1:numel(R_idx)
    if isnan(R_idx(k)), continue; end
    s_start = R_idx(k);
    s_end   = min(R_idx(k) + round(0.08 * fs), N); 
    if s_end > s_start
        [~, s_loc] = min(ecg(s_start:s_end));
        S_idx(k) = s_start + s_loc - 1;
    end
end

%% 4. Detect Q peaks (The narrow minima immediately BEFORE R)
Q_idx = NaN(size(R_idx));
for k = 1:numel(R_idx)
    if isnan(R_idx(k)), continue; end
    q_start = max(R_idx(k) - round(0.06 * fs), 1);
    q_end   = R_idx(k);
    if q_end > q_start
        [~, q_loc] = min(ecg(q_start:q_end));
        Q_idx(k) = q_start + q_loc - 1;
    end
end

%% 5. Detect P peaks (The hump BEFORE Q - Distance Penalized)
P_idx = NaN(size(R_idx));
for k = 1:numel(R_idx)
    if isnan(Q_idx(k)), continue; end
    p_start = max(Q_idx(k) - round(0.20 * fs), 1);
    p_end   = max(Q_idx(k) - round(0.03 * fs), p_start + 1);
    
    segment_p = ecg(p_start:p_end);
    
    if length(segment_p) >= 3
        [pks_p, locs_p] = findpeaks(segment_p, 'MinPeakProminence', 0.002); % Low prominence to catch flat Ps
        if ~isempty(locs_p)
            % Calculate distance from the Q-wave
            % Chooses a peak that is high, but close to Q.
            distFromQ = length(segment_p) - locs_p;
            [~, bestP] = max(pks_p ./ (distFromQ + 1)); % Scoring
            P_idx(k) = p_start + locs_p(bestP) - 1;
        else
            [~, loc] = max(segment_p);
            P_idx(k) = p_start + loc - 1;
        end
    elseif ~isempty(segment_p)
        [~, loc] = max(segment_p);
        P_idx(k) = p_start + loc - 1;
    end
end

%% 6. Final Clean & Edge Trimming
% Only keep beats where R and T are present
valid = ~isnan(R_idx) & ~isnan(T_idx);
R_idx = R_idx(valid); Q_idx = Q_idx(valid); S_idx = S_idx(valid);
P_idx = P_idx(valid); T_idx = T_idx(valid);

if numel(R_idx) > 2
    R_idx = R_idx(2:end-1); Q_idx = Q_idx(2:end-1); S_idx = S_idx(2:end-1);
    P_idx = P_idx(2:end-1); T_idx = T_idx(2:end-1);
end
end