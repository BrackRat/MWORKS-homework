%% =========================================================
% 04
% result_evaluation.m
% 功能：
% 1. 加载原始信号数据与滤波结果
% 2. 计算滤波前后的 SNR（信噪比）与 MSE（均方误差）
% 3. 对比因果滤波与零相位滤波的效果
% 4. 比较不同滤波器阶数、截止频率对降噪效果的影响
% 5. 绘制误差对比图与参数对比图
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

fprintf('\n----------------------------------------\n');
fprintf('滤波前后指标对比（%d 阶，截止 %.0f Hz）\n', filterOrder, cutoffFreq);
fprintf('----------------------------------------\n');
fprintf('%-24s %10s %10s\n', '', 'SNR / dB', 'MSE');
fprintf('%-24s %10.4f %10.6f\n', '滤波前（含噪信号）', snrBefore, mseBefore);
fprintf('%-24s %10.4f %10.6f\n', '因果滤波 filter', snrCausal, mseCausal);
fprintf('%-24s %10.4f %10.6f\n', '零相位滤波 filtfilt', snrAfter, mseAfter);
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

fprintf('\n----------------------------------------\n');
fprintf('不同参数下零相位滤波 SNR / dB\n');
fprintf('----------------------------------------\n');
fprintf('%8s', '阶数');
fprintf('%10.0f Hz', cutoffList);
fprintf('\n');
for i = 1:length(orderList)
    fprintf('%8d', orderList(i));
    fprintf('%13.4f', snrTable(i, :));
    fprintf('\n');
end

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


%% 6. 绘制滤波前后误差对比图

figError = figure('Name', 'Error Comparison');

subplot(2,1,1);
plot(t, errorBefore, 'Color', [0.65 0.65 0.65]);
hold on;
plot(t, errorAfter, 'r', 'LineWidth', 1);
grid on;
xlabel('Time / s');
ylabel('Error');
title('Error vs Clean Signal: Before vs After Filtering');
legend('Before (Noisy - Clean)', 'After (Filtered - Clean)');
xlim([0 0.2]);

subplot(2,1,2);
plot(t, cleanSignal, 'k', 'LineWidth', 1);
hold on;
plot(t, filteredSignal, 'r--', 'LineWidth', 1);
grid on;
xlabel('Time / s');
ylabel('Amplitude');
title(sprintf('Filtered Signal vs Original (SNR %.2f dB -> %.2f dB)', snrBefore, snrAfter));
legend('Clean', 'Filtered');
xlim([0 0.2]);


%% 7. 绘制参数对比图

figParam = figure('Name', 'Parameter Comparison');

plot(cutoffList, snrTable(1,:), '-o', 'LineWidth', 1);
hold on;
plot(cutoffList, snrTable(2,:), '-s', 'LineWidth', 1);
plot(cutoffList, snrTable(3,:), '-^', 'LineWidth', 1);
grid on;
xlabel('Cutoff Frequency / Hz');
ylabel('SNR / dB');
title('Zero-Phase Butterworth: SNR vs Cutoff Frequency');
legend('Order 2', 'Order 4', 'Order 6');


%% 8. 保存所有图片

saveas(figError, 'figures/evaluation/evaluation_error.png');
saveas(figParam, 'figures/evaluation/evaluation_parameter.png');

fprintf('\n评价图已保存至：figures/evaluation/\n');


%% 9. 保存评价结果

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
