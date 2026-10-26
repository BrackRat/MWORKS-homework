%% =========================================================
% 02
% fft_analysis.m
% 功能：
% 1. 加载含噪正弦信号数据
% 2. 对纯净信号与含噪信号执行 FFT
% 3. 计算单边幅度谱与相位谱
% 4. 引入 Hamming 窗函数对比频谱泄露抑制效果
% 5. 绘制幅频、相频特性曲线
% 6. 分析信号与噪声的频域分布特征
% 7. 保存频谱分析结果，供滤波模块使用
% ==========================================================

%% 1. 加载统一实验数据

load('data/signal_data.mat');

fprintf('========================================\n');
fprintf('傅里叶变换频谱分析\n');
fprintf('========================================\n');
fprintf('已加载统一实验数据：data/signal_data.mat\n');
fprintf('采样频率 Fs = %.0f Hz, 采样点数 N = %d\n', Fs, N);
fprintf('原始信号频率 f0 = %.0f Hz\n', f0);


%% 2. 构造频率轴

% 双边频率轴
freqAxisDouble = (0:N-1) * (Fs / N);

% 单边频率轴（只取 0 ~ Fs/2）
N_single = floor(N/2) + 1;
freqAxisSingle = (0:N_single-1) * (Fs / N);


%% 3. 对纯净信号执行 FFT

cleanFFT = fft(cleanSignal);

% 双边幅度谱（归一化）
cleanAmpDouble = abs(cleanFFT) / N;

% 单边幅度谱（除 DC 和 Nyquist 点外乘以 2）
cleanAmpSingle = cleanAmpDouble(1:N_single);
cleanAmpSingle(2:end-1) = 2 * cleanAmpSingle(2:end-1);

% 单边相位谱
cleanPhaseSingle = angle(cleanFFT(1:N_single));


%% 4. 对含噪信号执行 FFT

noisyFFT = fft(noisySignal);

% 双边幅度谱（归一化）
noisyAmpDouble = abs(noisyFFT) / N;

% 单边幅度谱
noisyAmpSingle = noisyAmpDouble(1:N_single);
noisyAmpSingle(2:end-1) = 2 * noisyAmpSingle(2:end-1);

% 单边相位谱
noisyPhaseSingle = angle(noisyFFT(1:N_single));


%% 5. 引入 Hamming 窗抑制频谱泄露

% 生成 Hamming 窗（手动实现，避免依赖工具箱）
% hammingWin = hamming(N)';
nIdx = 0:N-1;
hammingWin = 0.54 - 0.46 * cos(2*pi * nIdx / (N-1));

% 对含噪信号加窗
noisyWindowed = noisySignal .* hammingWin;

% 对加窗后的含噪信号执行 FFT
windowedFFT = fft(noisyWindowed);

% 双边幅度谱
windowedAmpDouble = abs(windowedFFT) / N;

% 单边幅度谱
windowedAmpSingle = windowedAmpDouble(1:N_single);
windowedAmpSingle(2:end-1) = 2 * windowedAmpSingle(2:end-1);

% 单边相位谱
windowedPhaseSingle = angle(windowedFFT(1:N_single));


%% 6. 输出频域分析信息

fprintf('\n----------------------------------------\n');
fprintf('频域分析结果\n');
fprintf('----------------------------------------\n');

% 找到纯净信号频谱的峰值
[cleanPeak, cleanPeakIdx] = max(cleanAmpSingle);
cleanPeakFreq = freqAxisSingle(cleanPeakIdx);
fprintf('纯净信号主频峰值：%.4f Hz, 幅值 = %.4f\n', cleanPeakFreq, cleanPeak);

% 找到含噪信号频谱的峰值
[noisyPeak, noisyPeakIdx] = max(noisyAmpSingle);
noisyPeakFreq = freqAxisSingle(noisyPeakIdx);
fprintf('含噪信号主频峰值：%.4f Hz, 幅值 = %.4f\n', noisyPeakFreq, noisyPeak);

% 分析噪声频域分布（估算噪声的频谱能量分布）
signalBandMask = abs(freqAxisSingle - f0) < 10;
noiseBandMask = ~signalBandMask;
noiseBandEnergy = sum(noisyAmpSingle(noiseBandMask).^2);
totalEnergy = sum(noisyAmpSingle.^2);
noiseRatio = noiseBandEnergy / totalEnergy;
fprintf('噪声带能量占比（排除主频±10Hz）：%.2f%%\n', noiseRatio * 100);

% 分析高频噪声分布（100Hz以上）
highFreqMask = freqAxisSingle > 100;
highFreqEnergy = sum(noisyAmpSingle(highFreqMask).^2);
fprintf('100Hz 以上高频噪声能量占比：%.2f%%\n', highFreqEnergy / totalEnergy * 100);

% 分析 80Hz 附近的噪声衰减情况
cutoffIdx = find(freqAxisSingle <= 80, 1, 'last');
belowCutoffEnergy = sum(noisyAmpSingle(1:cutoffIdx).^2);
aboveCutoffEnergy = sum(noisyAmpSingle(cutoffIdx+1:end).^2);
fprintf('80Hz 以下能量占比：%.2f%%\n', belowCutoffEnergy / totalEnergy * 100);
fprintf('80Hz 以上能量占比：%.2f%%\n', aboveCutoffEnergy / totalEnergy * 100);

fprintf('\n分析结论：\n');
fprintf('  有效信号集中在 %.0f Hz 附近，\n', f0);
fprintf('  噪声在整个频带上分布较为均匀（白噪声特性），\n');
fprintf('  80Hz 以上噪声能量占比约 %.1f%%，可通过低通滤波器抑制。\n', aboveCutoffEnergy / totalEnergy * 100);
fprintf('  建议使用截止频率 80Hz 左右的低通滤波器。\n');


%% 7. 建立图片文件夹

if ~exist('figures/spectrum', 'dir')
    mkdir('figures/spectrum');
end


%% 8. 绘制幅频特性曲线（纯净信号 vs 含噪信号 vs 加窗信号）

plot_style;

figAmp = figure('Name', 'Amplitude Spectrum', 'Color', 'w', 'Position', figWide);
tiledlayout(3, 1, 'TileSpacing', 'loose', 'Padding', 'compact');

nexttile;
plot(freqAxisSingle, cleanAmpSingle, 'Color', colorInk, 'LineWidth', lineMain);
hold on;
text(cleanPeakFreq + 8, cleanPeak * 0.9, sprintf('%.0f Hz，幅值 %.2f', cleanPeakFreq, cleanPeak), ...
    'FontName', fontName, 'FontSize', legendFontSize, 'Color', colorMuted);
grid on;
ylabel('幅值');
title('(a) 原始信号单边幅度谱');
xlim([0 Fs/2]);
ylim([0 1.15]);
styleAxes(gca);

nexttile;
plot(freqAxisSingle, noisyAmpSingle, 'Color', colorMuted, 'LineWidth', lineThin);
hold on;
text(noisyPeakFreq + 8, noisyPeak * 0.9, sprintf('%.0f Hz，幅值 %.2f', noisyPeakFreq, noisyPeak), ...
    'FontName', fontName, 'FontSize', legendFontSize, 'Color', colorMuted);
grid on;
ylabel('幅值');
title('(b) 含噪信号单边幅度谱');
xlim([0 Fs/2]);
ylim([0 1.15]);
styleAxes(gca);

nexttile;
plot(freqAxisSingle, noisyAmpSingle, 'Color', colorGray, 'LineWidth', lineThin);
hold on;
plot(freqAxisSingle, windowedAmpSingle, 'Color', colorAqua, 'LineWidth', lineMain);
grid on;
xlabel('频率 f / Hz');
ylabel('幅值');
title('(c) 矩形窗与 Hamming 窗幅度谱对比');
lg = legend({'矩形窗（不加窗）', 'Hamming 窗'}, 'Location', 'northeast');
styleLegend(lg);
xlim([0 Fs/2]);
ylim([0 1.15]);
styleAxes(gca);


%% 9. 绘制局部放大图（聚焦主频区域）

figAmpZoom = figure('Name', 'Amplitude Spectrum - Zoom', 'Color', 'w', 'Position', figTall);
tiledlayout(2, 1, 'TileSpacing', 'loose', 'Padding', 'compact');

nexttile;
plot(freqAxisSingle, noisyAmpSingle, '-o', 'Color', colorMuted, 'LineWidth', lineThin, ...
    'MarkerSize', 3, 'MarkerFaceColor', colorMuted);
hold on;
xline(f0, '--', 'Color', colorMuted);
grid on;
ylabel('幅值');
title(sprintf('(a) 含噪信号在 f0 = %.0f Hz 附近的幅度谱', f0));
xlim([20 80]);
ylim([0 1.1]);
styleAxes(gca);

nexttile;
plot(freqAxisSingle, noisyAmpSingle, '-o', 'Color', colorGray, 'LineWidth', lineThin, ...
    'MarkerSize', 3, 'MarkerFaceColor', colorGray);
hold on;
plot(freqAxisSingle, windowedAmpSingle, '-o', 'Color', colorAqua, 'LineWidth', lineMain, ...
    'MarkerSize', 3, 'MarkerFaceColor', colorAqua);
grid on;
xlabel('频率 f / Hz');
ylabel('幅值');
title('(b) 矩形窗与 Hamming 窗对比（局部放大）');
lg = legend({'矩形窗', 'Hamming 窗'}, 'Location', 'northeast');
styleLegend(lg);
xlim([20 80]);
ylim([0 1.1]);
styleAxes(gca);


%% 10. 绘制相频特性曲线

% 幅值近似为 0 的频点相位没有物理意义，用散点表示，并标出主频处的相位
[f0Dist, f0Idx] = min(abs(freqAxisSingle - f0));

figPhase = figure('Name', 'Phase Spectrum', 'Color', 'w', 'Position', figTall);
tiledlayout(2, 1, 'TileSpacing', 'loose', 'Padding', 'compact');

nexttile;
plot(freqAxisSingle, cleanPhaseSingle * 180/pi, '.', 'Color', colorGray, 'MarkerSize', 5);
hold on;
plot(f0, cleanPhaseSingle(f0Idx) * 180/pi, 'o', 'Color', colorInk, ...
    'MarkerFaceColor', colorInk, 'MarkerSize', 6);
text(f0 + 10, cleanPhaseSingle(f0Idx) * 180/pi, ...
    sprintf('%.0f Hz：%.1f°', f0, cleanPhaseSingle(f0Idx) * 180/pi), ...
    'FontName', fontName, 'FontSize', legendFontSize, 'Color', colorInk);
grid on;
ylabel('相位 / °');
title('(a) 原始信号单边相位谱');
xlim([0 Fs/2]);
ylim([-200 200]);
set(gca, 'YTick', -180:90:180);
styleAxes(gca);

nexttile;
plot(freqAxisSingle, noisyPhaseSingle * 180/pi, '.', 'Color', colorGray, 'MarkerSize', 5);
hold on;
plot(f0, noisyPhaseSingle(f0Idx) * 180/pi, 'o', 'Color', colorInk, ...
    'MarkerFaceColor', colorInk, 'MarkerSize', 6);
text(f0 + 10, noisyPhaseSingle(f0Idx) * 180/pi, ...
    sprintf('%.0f Hz：%.1f°', f0, noisyPhaseSingle(f0Idx) * 180/pi), ...
    'FontName', fontName, 'FontSize', legendFontSize, 'Color', colorInk);
grid on;
xlabel('频率 f / Hz');
ylabel('相位 / °');
title('(b) 含噪信号单边相位谱');
xlim([0 Fs/2]);
ylim([-200 200]);
set(gca, 'YTick', -180:90:180);
styleAxes(gca);


%% 11. 绘制加窗前后时域对比图

figWindow = figure('Name', 'Windowing Effect', 'Color', 'w', 'Position', figWide);
tiledlayout(3, 1, 'TileSpacing', 'loose', 'Padding', 'compact');

nexttile;
plot(t, noisySignal, 'Color', colorMuted, 'LineWidth', lineThin);
grid on;
ylabel('幅值');
title('(a) 含噪信号（矩形窗，即不加窗）');
xlim([0 duration]);
styleAxes(gca);

nexttile;
plot(t, hammingWin, 'Color', colorInk, 'LineWidth', lineMain);
grid on;
ylabel('窗函数值');
title(sprintf('(b) Hamming 窗（N = %d）', N));
xlim([0 duration]);
ylim([0 1.1]);
styleAxes(gca);

nexttile;
plot(t, noisyWindowed, 'Color', colorAqua, 'LineWidth', lineThin);
grid on;
xlabel('时间 t / s');
ylabel('幅值');
title('(c) 加 Hamming 窗后的含噪信号');
xlim([0 duration]);
styleAxes(gca);


%% 12. 保存所有图片

exportgraphics(figAmp, 'figures/spectrum/spectrum_amplitude.png', 'Resolution', exportDPI);
exportgraphics(figAmpZoom, 'figures/spectrum/spectrum_amplitude_zoom.png', 'Resolution', exportDPI);
exportgraphics(figPhase, 'figures/spectrum/spectrum_phase.png', 'Resolution', exportDPI);
exportgraphics(figWindow, 'figures/spectrum/spectrum_windowing.png', 'Resolution', exportDPI);

fprintf('\n频谱图已保存至：figures/spectrum/\n');


%% 13. 保存 FFT 分析结果（供滤波模块使用）

save('data/fft_results.mat', ...
    'Fs', ...
    'N', ...
    'f0', ...
    't', ...
    'freqAxisDouble', ...
    'freqAxisSingle', ...
    'N_single', ...
    'cleanFFT', ...
    'noisyFFT', ...
    'windowedFFT', ...
    'cleanAmpDouble', ...
    'noisyAmpDouble', ...
    'windowedAmpDouble', ...
    'cleanAmpSingle', ...
    'noisyAmpSingle', ...
    'windowedAmpSingle', ...
    'cleanPhaseSingle', ...
    'noisyPhaseSingle', ...
    'windowedPhaseSingle', ...
    'hammingWin', ...
    'noisyWindowed', ...
    'cleanPeakFreq', ...
    'noisyPeakFreq');

fprintf('FFT 结果已保存至：data/fft_results.mat\n');
fprintf('========================================\n');
fprintf('傅里叶变换频谱分析完成\n');
fprintf('========================================\n');
