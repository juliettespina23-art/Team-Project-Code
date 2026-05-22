function runIndependentTTests(watchTable, medicalTable, groupName)

alpha = 0.05;

% Extract data into cell arrays (matching variables)
watch_data = {
    watchTable.RR
    watchTable.HR
    watchTable.PR
    watchTable.QRS
    watchTable.QTcF
};

medical_data = {
    medicalTable.RR
    medicalTable.HR
    medicalTable.PR
    medicalTable.QRS
    medicalTable.QTcF
};

metricNames = {'RR','HR','PR','QRS','QTcF'};

fprintf('\n============================================\n');
fprintf('Independent t-tests: %s vs Medical\n', groupName);
fprintf('============================================\n');

for i = 1:length(metricNames)

    watch = watch_data{i};
    med = medical_data{i};

    % Remove NaNs (
    watch = watch(~isnan(watch));
    med = med(~isnan(med));

    fprintf('\n-------- T-test for metric: %s --------\n', metricNames{i});

    % Variance test
    [hVar,pVar] = vartest2(watch, med);
    fprintf('Variance test p = %.15g\n', pVar);

    if hVar == 0
        fprintf('Equal variances assumed; Standard independent t-test\n');
        [h,p,ci,stats] = ttest2(med, watch, 'Alpha', alpha);
    else
        fprintf('Unequal variances; Welch''s t-test\n');
        [h,p,ci,stats] = ttest2(med, watch, 'Alpha', alpha, 'Vartype','unequal');
    end

    % Display results
    fprintf('Mean Medical: %.10f\n', mean(med));
    fprintf('Mean %s: %.10f\n', groupName, mean(watch));
    fprintf('t(%.2f) = %.10f\n', stats.df, stats.tstat); %Degrees of freedom of the test and value of the test-statistic
    fprintf('p-value = %.12g\n', p);
    fprintf('95%% CI (Medical - %s): [%.10f, %.10f]\n', groupName, ci(1), ci(2));

    if h == 1
        fprintf('Result: Reject H0. Significant difference\n');
    else
        fprintf('Result: Fail to reject H0. No significant difference\n');
    end

end

end