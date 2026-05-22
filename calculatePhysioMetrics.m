function [RR_vec, HR_vec, QTcF_vec, QRS_vec, PR_vec] = calculatePhysioMetrics(R_idx, Q_idx, S_idx, P_idx,T_idx, t, fs)

%RR Interval
RR_vec = diff(R_idx) / fs;   % secondsa

%Heart Rate
HR_vec = 60 ./ RR_vec;

%QRS interval
QRS_vec = (S_idx - Q_idx) / fs;

%PR Interval
validP = ~isnan(P_idx);  % remove missing P waves
PR_vec = (R_idx(validP) - P_idx(validP)) / fs;

%QTcF Metric
validT = ~isnan(T_idx);  % remove missing P waves
QT = (T_idx(validT) - Q_idx(validT)) / fs;

% match vector sizes
n = min(length(QT), length(RR_vec));

QTcF_vec = QT(1:n) ./ (RR_vec(1:n).^(1/3));


%QTcF = QT ./ (RR.^(1/3));

end