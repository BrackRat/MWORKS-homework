%% =========================================================
% 04
% result_evaluation.m
% 功能：
% 1. 加载原始信号数据与滤波结果
% 2. 计算滤波前后的 SNR（信噪比）与 MSE（均方误差）
% 3. 对比因果滤波与零相位滤波的效果
% 4. 比较不同滤波器阶数、截止频率对降噪效果的影响
% 5. 绘制指标对比图、误差对比图与参数对比图
% 6. 保存评价结果
% ==========================================================

%% 1. 加载统一实验数据与滤波结果

load('data/signal_data.mat');
load('data/filter_results.mat');

fprintf('========================================\n');
fprintf('滤波结果评价\n');
fprintf('========================================\n');


%% 2. 计算滤波前后的 MSE 与 SNR

% SNR = 10*log10(原始信号功率 / 误差功率)，误差 = 输出 - 原始纯净信号
errorBefore = noisySignal - cleanSignal;
errorAfter = filteredSignal - cleanSignal;
errorCausal = filteredCausal - cleanSignal;

mseBefore = mean(errorBefore.^2);
mseAfter = mean(errorAfter.^2);
mseCausal = mean(errorCausal.^2);

snrAfter = 10 * log10(signalPower / mseAfter);
snrCausal = 10 * log10(signalPower / mseCausal);
snrGain = snrAfter - snrBefore;

% 中文标签放在每行末尾，避免中英文宽度不同导致表格错位
fprintf('\n表 1  滤波前后指标对比（%d 阶 Butterworth，截止 %.0f Hz）\n', filterOrder, cutoffFreq);
fprintf('------------------------------------------------------------\n');
fprintf('%10s  %10s    %s\n', 'SNR / dB', 'MSE', '信号');
fprintf('------------------------------------------------------------\n');
fprintf('%10.4f  %10.6f    %s\n', snrBefore, mseBefore, '滤波前（含噪信号）');
fprintf('%10.4f  %10.6f    %s\n', snrCausal, mseCausal, '因果滤波 filter');
fprintf('%10.4f  %10.6f    %s\n', snrAfter, mseAfter, '零相位滤波 filtfilt');
fprintf('------------------------------------------------------------\n');
fprintf('零相位滤波 SNR 提升：%.4f dB\n', snrGain);


%% 3. 不同滤波器参数对比（零相位滤波）

orderList = [2 4 6];
cutoffList = [60 80 100 120];
snrTable = zeros(length(orderList), length(cutoffList));

for i = 1:length(orderList)
    for j = 1:length(cutoffList)
        [bTest, aTest] = butter(orderList(i), cutoffList(j) / (Fs/2));
        yTest = filtfilt(bTest, aTest, noisySignal);
        snrTable(i, j) = 10 * log10(signalPower / mean((yTest - cleanSignal).^2));
    end
end

fprintf('\n表 2  不同参数下零相位滤波 SNR / dB\n');
fprintf('------------------------------------------------------------\n');
fprintf('%6s', 'Order');
fprintf('%11.0f Hz', cutoffList);
fprintf('\n');
fprintf('------------------------------------------------------------\n');
for i = 1:length(orderList)
    fprintf('%6d', orderList(i));
    fprintf('%14.4f', snrTable(i, :));
    fprintf('\n');
end
fprintf('------------------------------------------------------------\n');

[bestSnr, bestIdx] = max(snrTable(:));
[bestI, bestJ] = ind2sub(size(snrTable), bestIdx);
fprintf('本组数据下 SNR 最高：%d 阶，截止 %.0f Hz，SNR = %.4f dB\n', ...
    orderList(bestI), cutoffList(bestJ), bestSnr);


%% 4. 输出分析结论

fprintf('\n分析结论：\n');
fprintf('  零相位滤波后 SNR 由 %.2f dB 提升至 %.2f dB，MSE 由 %.4f 降至 %.4f，\n', ...
    snrBefore, snrAfter, mseBefore, mseAfter);
fprintf('  说明低通滤波有效抑制了 %.0f Hz 以上的高频噪声。\n', cutoffFreq);
fprintf('  因果滤波存在相位延迟，输出与原始信号错位，因此按误差计算的 SNR 偏低。\n');
fprintf('  截止频率过低会衰减 %.0f Hz 有效信号，过高则保留更多噪声。\n', f0);


%% 5. 建立图片文件夹

if ~exist('figures/evaluation', 'dir')
    mkdir('figures/evaluation');
end

plot_style;


%% 6. 绘制 SNR / MSE 指标对比图

metricNames = {'滤波前', '因果滤波', '零相位滤波'};
metricColors = [colorGray; colorOrange; colorBlue];
snrValues = [snrBefore snrCausal snrAfter];
mseValues = [mseBefore mseCausal mseAfter];

figMetrics = figure('Name', 'Metric Comparison', 'Color', 'w', 'Position', figPair);
tiledlayout(1, 2, 'TileSpacing', 'loose', 'Padding', 'compact');

nexttile;
for k = 1:3
    % 用 fill 绘制柱形，保证每根柱子颜色与宽度可控
    fill([k-0.3 k+0.3 k+0.3 k-0.3], [0 0 snrValues(k) snrValues(k)], metricColors(k, :), 'EdgeColor', 'none');
    hold on;
    if snrValues(k) >= 0
        text(k, snrValues(k) + 0.6, sprintf('%.2f', snrValues(k)), ...
            'HorizontalAlignment', 'center', 'FontName', fontName, 'FontSize', fontSize, 'Color', colorAxis);
    else
        text(k, snrValues(k) - 0.9, sprintf('%.2f', snrValues(k)), ...
            'HorizontalAlignment', 'center', 'FontName', fontName, 'FontSize', fontSize, 'Color', colorAxis);
    end
end
plot([0.4 3.6], [0 0], 'Color', colorAxis, 'LineWidth', 0.8);
grid on;
ylabel('SNR / dB');
title('(a) 信噪比 SNR（越高越好）');
xlim([0.4 3.6]);
ylim([-6 16]);
xticks([1 2 3]);
xticklabels(metricNames);
styleAxes(gca);

nexttile;
for k = 1:3
    fill([k-0.3 k+0.3 k+0.3 k-0.3], [0 0 mseValues(k) mseValues(k)], metricColors(k, :), 'EdgeColor', 'none');
    hold on;
    text(k, mseValues(k) + 0.05, sprintf('%.4f', mseValues(k)), ...
        'HorizontalAlignment', 'center', 'FontName', fontName, 'FontSize', fontSize, 'Color', colorAxis);
end
grid on;
ylabel('MSE');
title('(b) 均方误差 MSE（越低越好）');
xlim([0.4 3.6]);
ylim([0 1.4]);
xticks([1 2 3]);
xticklabels(metricNames);
styleAxes(gca);


%% 7. 绘制滤波前后误差对比图

figError = figure('Name', 'Error Comparison', 'Color', 'w', 'Position', figTall);
tiledlayout(2, 1, 'TileSpacing', 'loose', 'Padding', 'compact');

nexttile;
plot(t, errorBefore, 'Color', colorGray, 'LineWidth', lineThin);
hold on;
plot(t, errorAfter, 'Color', colorBlue, 'LineWidth', lineMain);
grid on;
ylabel('误差');
title(sprintf('(a) 相对原始信号的误差（MSE：%.4f → %.4f）', mseBefore, mseAfter));
lg = legend({'滤波前误差', '零相位滤波后误差'}, 'Location', 'northeast', 'NumColumns', 2);
styleLegend(lg);
xlim([0 0.2]);
ylim([-1.5 1.9]);
set(gca, 'YTick', [-1 -0.5 0 0.5 1]);
styleAxes(gca);

nexttile;
plot(t, cleanSignal, '--', 'Color', colorInk, 'LineWidth', lineThin);
hold on;
plot(t, filteredSignal, 'Color', colorBlue, 'LineWidth', lineMain);
grid on;
xlabel('时间 t / s');
ylabel('幅值');
title(sprintf('(b) 滤波输出与原始信号（SNR：%.2f dB → %.2f dB）', snrBefore, snrAfter));
lg = legend({'原始信号', '零相位滤波输出'}, 'Location', 'northeast', 'NumColumns', 2);
styleLegend(lg);
xlim([0 0.2]);
ylim([-1.6 2.3]);
set(gca, 'YTick', [-1 0 1]);
styleAxes(gca);


%% 8. 绘制参数对比图（折线图 + 热力图）

% 阶数是有序变量，用同一色系由浅到深表示
orderColors = colorRamp([28 46 64], :);

figParam = figure('Name', 'Parameter Comparison', 'Color', 'w', 'Position', figPair);
tiledlayout(1, 2, 'TileSpacing', 'loose', 'Padding', 'compact');

nexttile;
for i = 1:length(orderList)
    plot(cutoffList, snrTable(i, :), '-o', 'Color', orderColors(i, :), 'LineWidth', lineMain, ...
        'MarkerSize', 6, 'MarkerFaceColor', orderColors(i, :));
    hold on;
end
plot(cutoffFreq, snrAfter, 'o', 'Color', colorOrange, 'LineWidth', 1.5, 'MarkerSize', 12);
text(cutoffFreq + 3, snrAfter + 0.3, '本实验参数', ...
    'FontName', fontName, 'FontSize', legendFontSize, 'Color', colorOrange);
grid on;
xlabel('截止频率 / Hz');
ylabel('SNR / dB');
title('(a) SNR 随截止频率的变化');
lg = legend({'2 阶', '4 阶', '6 阶'}, 'Location', 'southeast');
styleLegend(lg);
xlim([55 125]);
ylim([8.5 15]);
set(gca, 'XTick', cutoffList);
styleAxes(gca);

nexttile;
imagesc(cutoffList, orderList, snrTable);
colormap(gca, colorRamp);
colorbar;
hold on;
snrMid = (min(snrTable(:)) + max(snrTable(:))) / 2;
for i = 1:length(orderList)
    for j = 1:length(cutoffList)
        if snrTable(i, j) > snrMid
            cellTextColor = [1 1 1];
        else
            cellTextColor = colorInk;
        end
        text(cutoffList(j), orderList(i), sprintf('%.2f', snrTable(i, j)), ...
            'HorizontalAlignment', 'center', 'FontName', fontName, 'FontSize', fontSize, ...
            'Color', cellTextColor);
    end
end
rectangle('Position', [cutoffFreq - 10, filterOrder - 1, 20, 2], 'EdgeColor', colorOrange, 'LineWidth', 2);
xlabel('截止频率 / Hz');
ylabel('滤波器阶数');
title('(b) 各参数组合的 SNR / dB（橙框为本实验参数）');
set(gca, 'XTick', cutoffList, 'YTick', orderList);
styleAxes(gca);


%% 9. 保存所有图片

exportgraphics(figMetrics, 'figures/evaluation/evaluation_metrics.png', 'Resolution', exportDPI);
exportgraphics(figError, 'figures/evaluation/evaluation_error.png', 'Resolution', exportDPI);
exportgraphics(figParam, 'figures/evaluation/evaluation_parameter.png', 'Resolution', exportDPI);

fprintf('\n评价图已保存至：figures/evaluation/\n');


%% 10. 保存评价结果

save('data/evaluation_results.mat', ...
    'snrBefore', ...
    'snrAfter', ...
    'snrCausal', ...
    'snrGain', ...
    'mseBefore', ...
    'mseAfter', ...
    'mseCausal', ...
    'orderList', ...
    'cutoffList', ...
    'snrTable');

fprintf('评价结果已保存至：data/evaluation_results.mat\n');
fprintf('========================================\n');
fprintf('滤波结果评价完成\n');
fprintf('========================================\n');
