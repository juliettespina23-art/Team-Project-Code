function runANOVA(apple, samsung, google)

metrics = {'RR','HR','PR','QRS','QTcF'};

fprintf('\n============================================\n');
fprintf('ANOVA (Apple vs Samsung vs Google)\n');
fprintf('============================================\n');

%  Align participants across ALL THREE 
[commonIDs, ia, ib] = intersect(apple.Participant, samsung.Participant);
apple = apple(ia,:);
samsung = samsung(ib,:);

[commonIDs, ia, ic] = intersect(commonIDs, google.Participant);
apple = apple(ia,:);
samsung = samsung(ia,:);
google = google(ic,:);

fprintf('Number of matched participants: %d\n', length(commonIDs));

for i = 1:length(metrics)

    m = metrics{i};

    A = apple.(m);
    S = samsung.(m);
    G = google.(m);

    % Remove NaNs
    valid = ~isnan(A) & ~isnan(S) & ~isnan(G);
    A = A(valid);
    S = S(valid);
    G = G(valid);

    fprintf('\n======== ANOVA for metric: %s ========\n', m);

    % Table for ranova
    T = table(A, S, G, 'VariableNames', {'Apple','Samsung','Google'});

    Meas = table({'Apple';'Samsung';'Google'}, 'VariableNames', {'Device'});

    rm = fitrm(T, 'Apple-Google ~ 1', 'WithinDesign', Meas);

    ranovatbl = ranova(rm);

    disp(ranovatbl)

     p_value = ranovatbl.pValue(1);
    df1 = ranovatbl.DF(1);
    df2 = ranovatbl.DF(2);

    Result = table(p_value, df1, df2, ...
    'VariableNames', {'p_value','DF_num','DF_den'});

    disp(Result)
end

end