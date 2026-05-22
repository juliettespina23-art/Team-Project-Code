function [R_idx, Q_idx, S_idx, P_idx, T_idx] = detectECGP67G(ecg, fs)
ecg = ecg(:);
N   = length(ecg);

%% 1. Initial Peak Identification
[~, all_locs, all_widths] = findpeaks(ecg, 'MinPeakProminence', 0.04);
temp_R = [];

%% 2. Sharpness Sorting
minRWidth = 1.0; 
maxRWidth = 8.5; 

for i = 1:length(all_locs)
    if all_widths(i) >= minRWidth && all_widths(i) <= maxRWidth
        temp_R = [temp_R; all_locs(i)];
    end
end

%% 3. R peak selection and validation
% This ensures the R-peak that actually has a heartbeat following it is
% picked
refractoryLimit = round(0.4 * fs); 
final_R = [];

if ~isempty(temp_R)
    final_R = temp_R(1);
    for j = 2:length(temp_R)
        if (temp_R(j) - final_R(end)) > refractoryLimit
            final_R = [final_R; temp_R(j)];
        else
            % Look at the area immediately after them (100-300ms)
            % The real R-peak will have a higher area under the curve there because of the T-wave.
            win_check = round(0.3 * fs);
            check1 = sum(ecg(final_R(end) : min(final_R(end)+win_check, N)));
            check2 = sum(ecg(temp_R(j) : min(temp_R(j)+win_check, N)));
            
            if check2 > check1 && ecg(temp_R(j)) > 0.8 * ecg(final_R(end))
                final_R(end) = temp_R(j);
            end
        end
    end
end
R_idx = final_R;

%% 4. Secondary Peak Detection (Window-Validated)
T_idx = NaN(size(R_idx));
S_idx = NaN(size(R_idx));
Q_idx = NaN(size(R_idx));
P_idx = NaN(size(R_idx));

for k = 1:length(R_idx)
    % T-WAVE
    t_start = R_idx(k) + round(0.12 * fs); 
    if k < length(R_idx)
        t_end = R_idx(k+1) - round(0.10 * fs); 
    else
        t_end = min(R_idx(k) + round(0.45 * fs), N);
    end
    
    if t_end > t_start + 3
        segment_t = ecg(t_start:t_end);
        [~, t_locs] = findpeaks(segment_t, 'MinPeakDistance', round(0.1*fs), 'SortStr', 'descend');
        if ~isempty(t_locs)
            T_idx(k) = t_start + t_locs(1) - 1;
        else
            [~, localMax] = max(segment_t);
            T_idx(k) = t_start + localMax - 1;
        end
    end

    % S-WAVE 
    s_search = min(R_idx(k) + round(0.06 * fs), N);
    [~, s_loc] = min(ecg(R_idx(k):s_search));
    S_idx(k) = R_idx(k) + s_loc - 1;

    % Q-WAVE 
    q_search = max(R_idx(k) - round(0.05 * fs), 1);
    [~, q_loc] = min(ecg(q_search:R_idx(k)));
    Q_idx(k) = q_search + q_loc - 1;

    % P-WAVE 
    p_start = max(Q_idx(k) - round(0.22 * fs), 1);
    p_end   = max(Q_idx(k) - round(0.04 * fs), p_start);
    
    if p_end > p_start + 3
        segment_p = ecg(p_start:p_end);
        [~, p_locs] = findpeaks(segment_p, 'MinPeakProminence', 0.005);
        if ~isempty(p_locs)
            P_idx(k) = p_start + p_locs(end) - 1; 
        else
            [~, localMax] = max(segment_p);
            P_idx(k) = p_start + localMax - 1;
        end
    elseif p_end > p_start
        [~, localMax] = max(ecg(p_start:p_end));
        P_idx(k) = p_start + localMax - 1;
    end
end

%% 5. Clean Edges
if length(R_idx) > 2
    R_idx=R_idx(2:end-1); S_idx=S_idx(2:end-1); Q_idx=Q_idx(2:end-1); 
    P_idx=P_idx(2:end-1); T_idx=T_idx(2:end-1);
end
end