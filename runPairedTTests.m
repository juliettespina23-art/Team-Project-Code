function runPairedTTests(table1, table2, name1, name2)

alpha = 0.05;

metricNames = {'RR','HR','PR','QRS','QTcF'};

fprintf('\n============================================\n');
fprintf('Paired t-tests: %s vs %s\n', name1, name2);
fprintf('============================================\n');

% Align participants (like all P15, P19 etc)
[commonIDs, idx1, idx2] = intersect(table1.Participant, table2.Participant);

t1 = table1(idx1, :);
t2 = table2(idx2, :);

fprintf('Number of paired participants: %d\n', length(commonIDs)); % just a check for me

for i = 1:length(metricNames)

    m = metricNames{i};

    x = t1.(m);
    y = t2.(m);

    % Remove NaNs pairwise
    valid = ~isnan(x) & ~isnan(y);
    x = x(valid);
    y = y(valid);

    fprintf('\n-------- Paired T-test for metric: %s --------\n', m);

    % Paired t-test
    % Null Hypothesis: the average difference between the two watches = 0
    % Alternative: there is a difference in means
    [h,p,ci,stats] = ttest(x, y, 'Alpha', alpha);

    % Display results
    fprintf('Mean %s: %.10f\n', name1, mean(x));
    fprintf('Mean %s: %.10f\n', name2, mean(y));
    fprintf('Mean difference (%s - %s): %.10f\n', name1, name2, mean(x - y));
    fprintf('t(%d) = %.10f\n', stats.df, stats.tstat); % t = mean difference/ variability; '%d' is how many participants were used
    fprintf('p-value = %.12g\n', p); % how likely is the result?
    fprintf('95%% CI of difference: [%.10f, %.10f]\n', ci(1), ci(2)); % range where the true mean difference is likely to lie
   
    if h == 1
        fprintf('Result: Significant difference\n');
    else
        fprintf('Result: No significant difference\n');
    end

end

end