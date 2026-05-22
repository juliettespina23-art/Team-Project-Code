function plotGaussian(T_A, T_S, T_G, T_M)

    metricNames = {'RR', 'HR', 'PR', 'QRS', 'QTcF'};

    deviceTables = {T_A, T_S, T_G};
    deviceNames  = {'Apple', 'Samsung', 'Google'};

    % 1. WATCH vs MEDICAL
    for m = 1:length(metricNames)
        metric = metricNames{m};

        med = T_M{:, metric};
        med = med(~isnan(med));

        for i = 1:3
            watch = deviceTables{i}{:, metric};
            watch = watch(~isnan(watch));

            if isempty(watch) || isempty(med)
                continue;
            end

            figure('Name', ['Gaussian: ' deviceNames{i} ' vs Medical (' metric ')']);

            all_data = [watch; med];
            x = linspace(min(all_data)*0.8, max(all_data)*1.2, 200);

            y_med   = normpdf(x, mean(med), std(med));
            y_watch = normpdf(x, mean(watch), std(watch));

            plot(x, y_med, 'b', 'LineWidth', 2); hold on;
            plot(x, y_watch, 'r', 'LineWidth', 2);

            fill(x, y_med, 'b', 'FaceAlpha', 0.15, 'EdgeColor', 'none');
            fill(x, y_watch, 'r', 'FaceAlpha', 0.15, 'EdgeColor', 'none');

            xline(mean(med), 'b--');
            xline(mean(watch), 'r--');

            title(sprintf('%s vs Medical (%s)', deviceNames{i}, metric));
            xlabel('Metric Value');
            ylabel('Probability Density');
            legend('Medical', deviceNames{i});
            grid on;
            hold off;
        end
    end


    % WATCH vs WATCH 
    pairs = [1 2; 1 3; 2 3]; % Apple-Samsung, Apple-Google, Samsung-Google

    for m = 1:length(metricNames)
        metric = metricNames{m};

        for p = 1:size(pairs,1)

            i1 = pairs(p,1);
            i2 = pairs(p,2);

            data1 = deviceTables{i1}{:, metric};
            data2 = deviceTables{i2}{:, metric};

            data1 = data1(~isnan(data1));
            data2 = data2(~isnan(data2));

            if isempty(data1) || isempty(data2)
                continue;
            end

            figure('Name', ['Gaussian: ' deviceNames{i1} ' vs ' deviceNames{i2} ' (' metric ')']);

            combined = [data1; data2];
            x = linspace(min(combined)*0.9, max(combined)*1.1, 200);

            y1 = normpdf(x, mean(data1), std(data1));
            y2 = normpdf(x, mean(data2), std(data2));

            plot(x, y1, 'b', 'LineWidth', 2); hold on;
            plot(x, y2, 'r', 'LineWidth', 2);

            fill(x, y1, 'b', 'FaceAlpha', 0.2, 'EdgeColor', 'none');
            fill(x, y2, 'r', 'FaceAlpha', 0.2, 'EdgeColor', 'none');

            xline(mean(data1), 'b--');
            xline(mean(data2), 'r--');

            title(sprintf('Watch vs Watch: %s vs %s (%s)', ...
                deviceNames{i1}, deviceNames{i2}, metric));

            xlabel('Metric Value');
            ylabel('Probability Density');
            legend(deviceNames{i1}, deviceNames{i2});
            grid on;
            hold off;
        end
    end

end