%% =========================================================
% 03
% filter_processing.m
% 功能：
% 1. 加载含噪正弦信号数据与 FFT 分析结果
% 2. 设计 Butterworth 低通滤波器（阶数、截止频率见 config.m）
% 3. 对含噪信号进行滤波（单向因果滤波 filter / 零相位滤波 filtfilt）
% 4. 绘制滤波器频率响应
% 5. 对比滤波前后的时域波形与频谱
% 6. 保存滤波结果，供结果评价模块使用
% ==========================================================

%% 自动加载统一实验参数（filterOrder、cutoffFreq）
config;


%% 1. 加载统一实验数据

load('data/signal_data.mat');
load('data/fft_results.mat', 'freqAxisSingle', 'N_single', 'cleanAmpSingle', 'noisyAmpSingle');

fprintf('========================================\n');
fprintf('数字滤波处理\n');
fprintf('========================================\n');
fprintf('已加载统一实验数据：data/signal_data.mat\n');
fprintf('已加载 FFT 分析结果：data/fft_results.mat\n');


%% 2. 设计 Butterworth 低通滤波器

Wn = cutoffFreq / (Fs/2);                % 归一化截止频率
[b, a] = butter(filterOrder, Wn);

% 稳定性检查：所有极点都应在单位圆内
filterPoles = roots(a);
maxPoleRadius = max(abs(filterPoles));

fprintf('滤波器类型       = Butterworth 低通\n');
fprintf('滤波器阶数       = %d\n', filterOrder);
fprintf('截止频率         = %.0f Hz\n', cutoffFreq);
fprintf('最大极点半径     = %.4f（< 1 表示稳定）\n', maxPoleRadius);


%% 3. 计算滤波器频率响应

[responseH, responseW] = freqz(b, a, 2048);
responseFreq = responseW * Fs / (2*pi);
responseMagDB = 20 * log10(max(abs(responseH), 1e-12));
responsePhase = unwrap(angle(responseH)) * 180/pi;


%% 4. 对含噪信号进行滤波

% 单向因果滤波：可实时处理，但会引入相位延迟
filteredCausal = filter(b, a, noisySignal);

% 零相位滤波：正反向各滤一次，无相位延迟（离线处理，作为主要结果）
filteredSignal = filtfilt(b, a, noisySignal);


%% 5. 计算滤波后信号的单边幅度谱（与 fft_analysis.m 方法一致）

filteredFFT = fft(filteredSignal);
filteredAmpSingle = abs(filteredFFT(1:N_single)) / N;
filteredAmpSingle(2:end-1) = 2 * filteredAmpSingle(2:end-1);

causalFFT = fft(filteredCausal);
causalAmpSingle = abs(causalFFT(1:N_single)) / N;
causalAmpSingle(2:end-1) = 2 * causalAmpSingle(2:end-1);


%% 6. 建立图片文件夹

if ~exist('figures/filter', 'dir')
    mkdir('figures/filter');
end


%% 7. 绘制滤波器频率响应

plot_style;

% 主频 f0 处因果滤波的相位延迟（用于图中标注）
[f0Dist, f0RespIdx] = min(abs(responseFreq - f0));
causalDelayMs = -responsePhase(f0RespIdx) / 360 / f0 * 1000;

figResponse = figure('Name', 'Filter Frequency Response', 'Color', 'w', 'Position', figTall);
tiledlayout(2, 1, 'TileSpacing', 'loose', 'Padding', 'compact');

nexttile;
plot(responseFreq, responseMagDB, 'Color', colorOrange, 'LineWidth', lineMain);
hold on;
plot(responseFreq, 2 * responseMagDB, 'Color', colorBlue, 'LineWidth', lineMain);
xline(cutoffFreq, '--', 'Color', colorMuted);
text(cutoffFreq + 6, -90, sprintf('截止频率 %.0f Hz', cutoffFreq), 'FontName', fontName, 'FontSize', legendFontSize, 'Color', colorMuted);
grid on;
ylabel('增益 / dB');
title(sprintf('(a) %d 阶 Butterworth 低通滤波器幅频响应', filterOrder));
lg = legend({'单次滤波 |H(f)|', '零相位滤波 |H(f)|²'}, 'Location', 'northeast');
styleLegend(lg);
xlim([0 Fs/2]);
ylim([-100 5]);
styleAxes(gca);

nexttile;
plot(responseFreq, responsePhase, 'Color', colorOrange, 'LineWidth', lineMain);
hold on;
plot(responseFreq, zeros(size(responseFreq)), '--', 'Color', colorBlue, 'LineWidth', lineMain);
xline(cutoffFreq, '--', 'Color', colorMuted);
grid on;
xlabel('频率 f / Hz');
ylabel('相位 / °');
title(sprintf('(b) 相频响应（因果滤波在 %.0f Hz 处延迟约 %.1f ms）', f0, causalDelayMs));
lg = legend({'因果滤波 filter', '零相位滤波 filtfilt'}, 'Location', 'southwest');
styleLegend(lg);
xlim([0 Fs/2]);
ylim([-400 60]);
set(gca, 'YTick', [-360 -270 -180 -90 0]);
styleAxes(gca);


%% 8. 绘制滤波前后时域对比图

figTime = figure('Name', 'Filter Time Domain', 'Color', 'w', 'Position', figWide);
tiledlayout(3, 1, 'TileSpacing', 'loose', 'Padding', 'compact');

nexttile;
plot(t, noisySignal, 'Color', colorGray, 'LineWidth', lineThin);
hold on;
plot(t, cleanSignal, 'Color', colorInk, 'LineWidth', lineMain);
grid on;
ylabel('幅值');
title('(a) 滤波前：含噪信号与原始信号');
lg = legend({'含噪信号', '原始信号'}, 'Location', 'northeast', 'NumColumns', 2);
styleLegend(lg);
xlim([0 0.2]);
ylim([-2.2 3.0]);
set(gca, 'YTick', [-2 -1 0 1 2]);
styleAxes(gca);

nexttile;
plot(t, cleanSignal, '--', 'Color', colorInk, 'LineWidth', lineThin);
hold on;
plot(t, filteredCausal, 'Color', colorOrange, 'LineWidth', lineMain);
grid on;
ylabel('幅值');
title(sprintf('(b) 因果滤波 filter：输出滞后约 %.1f ms', causalDelayMs));
lg = legend({'原始信号', '因果滤波输出'}, 'Location', 'northeast', 'NumColumns', 2);
styleLegend(lg);
xlim([0 0.2]);
ylim([-1.6 2.3]);
set(gca, 'YTick', [-1 0 1]);
styleAxes(gca);

nexttile;
plot(t, cleanSignal, '--', 'Color', colorInk, 'LineWidth', lineThin);
hold on;
plot(t, filteredSignal, 'Color', colorBlue, 'LineWidth', lineMain);
grid on;
xlabel('时间 t / s');
ylabel('幅值');
title('(c) 零相位滤波 filtfilt：输出与原始信号相位一致');
lg = legend({'原始信号', '零相位滤波输出'}, 'Location', 'northeast', 'NumColumns', 2);
styleLegend(lg);
xlim([0 0.2]);
ylim([-1.6 2.3]);
set(gca, 'YTick', [-1 0 1]);
styleAxes(gca);


%% 9. 绘制滤波前后频谱对比图

figSpectrum = figure('Name', 'Filter Spectrum', 'Color', 'w', 'Position', figTall);
tiledlayout(2, 1, 'TileSpacing', 'loose', 'Padding', 'compact');

nexttile;
plot(freqAxisSingle, noisyAmpSingle, 'Color', colorGray, 'LineWidth', lineThin);
hold on;
plot(freqAxisSingle, filteredAmpSingle, 'Color', colorBlue, 'LineWidth', lineMain);
xline(cutoffFreq, '--', 'Color', colorMuted);
text(cutoffFreq + 6, 1.0, sprintf('截止频率 %.0f Hz', cutoffFreq), 'FontName', fontName, 'FontSize', legendFontSize, 'Color', colorMuted);
grid on;
ylabel('幅值');
title('(a) 滤波前后单边幅度谱（线性坐标）');
lg = legend({'滤波前（含噪信号）', '零相位滤波后'}, 'Location', 'northeast');
styleLegend(lg);
xlim([0 Fs/2]);
ylim([0 1.15]);
styleAxes(gca);

nexttile;
plot(freqAxisSingle, 20*log10(max(noisyAmpSingle, 1e-10)), 'Color', colorGray, 'LineWidth', lineThin);
hold on;
plot(freqAxisSingle, 20*log10(max(causalAmpSingle, 1e-10)), 'Color', colorOrange, 'LineWidth', lineMain);
plot(freqAxisSingle, 20*log10(max(filteredAmpSingle, 1e-10)), 'Color', colorBlue, 'LineWidth', lineMain);
xline(cutoffFreq, '--', 'Color', colorMuted);
grid on;
xlabel('频率 f / Hz');
ylabel('幅值 / dB');
title('(b) 滤波前后单边幅度谱（对数坐标）');
lg = legend({'滤波前（含噪信号）', '因果滤波 filter', '零相位滤波 filtfilt'}, ...
    'Location', 'northeast', 'NumColumns', 3);
styleLegend(lg);
xlim([0 Fs/2]);
ylim([-100 15]);
styleAxes(gca);


%% 10. 保存所有图片

exportgraphics(figResponse, 'figures/filter/filter_frequency_response.png', 'Resolution', exportDPI);
exportgraphics(figTime, 'figures/filter/filter_time_comparison.png', 'Resolution', exportDPI);
exportgraphics(figSpectrum, 'figures/filter/filter_spectrum_comparison.png', 'Resolution', exportDPI);

fprintf('\n滤波图已保存至：figures/filter/\n');


%% 11. 保存滤波结果（供结果评价模块使用）

save('data/filter_results.mat', ...
    'Fs', ...
    'N', ...
    'f0', ...
    't', ...
    'filterOrder', ...
    'cutoffFreq', ...
    'b', ...
    'a', ...
    'filterPoles', ...
    'maxPoleRadius', ...
    'filteredSignal', ...
    'filteredCausal', ...
    'freqAxisSingle', ...
    'filteredAmpSingle', ...
    'causalAmpSingle', ...
    'responseFreq', ...
    'responseMagDB', ...
    'responsePhase');

fprintf('滤波结果已保存至：data/filter_results.mat\n');
fprintf('========================================\n');
fprintf('数字滤波处理完成\n');
fprintf('========================================\n');
