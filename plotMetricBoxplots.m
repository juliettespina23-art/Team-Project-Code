function plotMetricBoxplots(T_A, T_S, T_G, T_M)

    metricNames = {'RR','HR','PR','QRS','QTcF'};
    deviceNames = {'Apple', 'Samsung', 'Google', 'Medical'};
    tables = {T_A, T_S, T_G, T_M};

    for m = 1:length(metricNames)
        metric = metricNames{m};

        figure('Name', ['Boxplot: ' metric]);

        all_vals = [];
        group_labels = [];

        for i = 1:4
            vals = tables{i}{:, metric};
            vals = vals(~isnan(vals));

            all_vals = [all_vals; vals];
            group_labels = [group_labels; repmat(deviceNames(i), length(vals), 1)];
        end

        boxplot(all_vals, categorical(group_labels, deviceNames));

        ylabel(metric);
        title(['Comparison Across Devices: ' metric]);
        grid on;
    end
end