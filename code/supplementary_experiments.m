%% =========================================================
% 05
% supplementary_experiments.m
% 功能：
% 1. 不同噪声强度下的降噪效果（每种强度重复多次取平均）
% 2. 非整周期信号的频谱泄露与 Hamming 窗的抑制效果
% 3. 滤波后信号的相位谱
% 4. 保存补充实验结果
% 说明：只读取已有数据，不修改 signal_data.mat 等共用文件
% ==========================================================

%% 1. 加载统一实验数据与滤波器

config;
load('data/signal_data.mat');
load('data/filter_results.mat', 'b', 'a', 'filteredSignal', 'filteredCausal');

fprintf('========================================\n');
fprintf('补充实验\n');
fprintf('========================================\n');

N_single = floor(N/2) + 1;
freqAxisSingle = (0:N_single-1) * (Fs / N);

if ~exist('figures/supplement', 'dir')
    mkdir('figures/supplement');
end

plot_style;
figPair = [100 100 680 330];          % 按报告版心设置，打印后文字约 8 磅
figTall = [100 100 680 430];


%% 2. 实验一：不同噪声强度

noiseList = [0.1 0.2 0.4 0.6 0.8 1.0];   % 噪声标准差
numTrials = 40;                          % 每种强度的重复次数

snrInTrials = zeros(numTrials, length(noiseList));
snrOutTrials = zeros(numTrials, length(noiseList));

rng(seed);    % 第 1 条噪声与共用数据中的噪声相同

for k = 1:numTrials
    % 各强度使用同一条单位噪声，只改变大小，便于公平比较
    unitNoise = randn(1, N);
    for j = 1:length(noiseList)
        testSignal = cleanSignal + noiseList(j) * unitNoise;
        testOutput = filtfilt(b, a, testSignal);
        snrInTrials(k, j) = 10 * log10(signalPower / mean((testSignal - cleanSignal).^2));
        snrOutTrials(k, j) = 10 * log10(signalPower / mean((testOutput - cleanSignal).^2));
    end
end

noiseSnrIn = mean(snrInTrials, 1);
noiseSnrOut = mean(snrOutTrials, 1);
noiseSnrStd = std(snrOutTrials, 0, 1);
noiseSnrGain = noiseSnrOut - noiseSnrIn;

fprintf('\n表 1  不同噪声强度下的零相位滤波效果（%d 次平均）\n', numTrials);
fprintf('------------------------------------------------------------\n');
fprintf('%8s  %10s  %10s  %10s  %10s\n', 'Noise', 'SNR in', 'SNR out', 'Std', 'Gain');
fprintf('------------------------------------------------------------\n');
for j = 1:length(noiseList)
    fprintf('%8.1f  %10.2f  %10.2f  %10.2f  %10.2f\n', ...
        noiseList(j), noiseSnrIn(j), noiseSnrOut(j), noiseSnrStd(j), noiseSnrGain(j));
end
fprintf('------------------------------------------------------------\n');

figNoise = figure('Name', 'Noise Level', 'Color', 'w', 'Position', figPair);
tiledlayout(1, 2, 'TileSpacing', 'loose', 'Padding', 'compact');

nexttile;
plot(noiseList, noiseSnrIn, '-o', 'Color', colorMuted, 'LineWidth', lineMain, ...
    'MarkerSize', 6, 'MarkerFaceColor', colorMuted);
hold on;
plot(noiseList, noiseSnrOut, '-o', 'Color', colorBlue, 'LineWidth', lineMain, ...
    'MarkerSize', 6, 'MarkerFaceColor', colorBlue);
grid on;
xlabel('噪声标准差');
ylabel('SNR / dB');
title('(a) 滤波前后的平均 SNR');
lg = legend({'滤波前', '零相位滤波后'}, 'Location', 'northeast');
styleLegend(lg);
xlim([0 1.1]);
ylim([-6 30]);
set(gca, 'XTick', [0.2 0.4 0.6 0.8 1.0]);
styleAxes(gca);

nexttile;
plot(noiseList, noiseSnrGain, '-o', 'Color', colorBlue, 'LineWidth', lineMain, ...
    'MarkerSize', 6, 'MarkerFaceColor', colorBlue);
hold on;
for j = 1:length(noiseList)
    text(noiseList(j), noiseSnrGain(j) + 0.35, sprintf('%.2f', noiseSnrGain(j)), ...
        'HorizontalAlignment', 'center', 'FontName', fontName, ...
        'FontSize', legendFontSize, 'Color', colorAxis);
end
grid on;
xlabel('噪声标准差');
ylabel('SNR 提升 / dB');
title('(b) SNR 提升量');
xlim([0 1.1]);
ylim([floor(min(noiseSnrGain)) - 1, ceil(max(noiseSnrGain)) + 1]);
set(gca, 'XTick', [0.2 0.4 0.6 0.8 1.0]);
styleAxes(gca);


%% 3. 实验二：频谱泄露与加窗

% 50 Hz 在 1 s 内是整周期；50.5 Hz 不是整周期，会产生泄露。不加噪声，便于观察
leakFreqList = [50 50.5];

nIdx = 0:N-1;
hammingWin = 0.54 - 0.46 * cos(2*pi * nIdx / (N-1));

leakRectAmp = zeros(2, N_single);
leakHammingAmp = zeros(2, N_single);
leakRectRatio = zeros(1, 2);
leakHammingRatio = zeros(1, 2);

for k = 1:2
    leakSignal = A * sin(2*pi*leakFreqList(k)*t);

    % 除以窗函数之和，补偿加窗造成的幅值下降
    rectSpec = abs(fft(leakSignal)) / N;
    hammingSpec = abs(fft(leakSignal .* hammingWin)) / sum(hammingWin);
    rectSpec = rectSpec(1:N_single);
    hammingSpec = hammingSpec(1:N_single);
    rectSpec(2:end-1) = 2 * rectSpec(2:end-1);
    hammingSpec(2:end-1) = 2 * hammingSpec(2:end-1);

    leakRectAmp(k, :) = rectSpec;
    leakHammingAmp(k, :) = hammingSpec;

    % 泄露占比：离信号频率 5 Hz 以外的能量 / 总能量
    farMask = abs(freqAxisSingle - leakFreqList(k)) > 5;
    leakRectRatio(k) = sum(rectSpec(farMask).^2) / sum(rectSpec.^2);
    leakHammingRatio(k) = sum(hammingSpec(farMask).^2) / sum(hammingSpec.^2);
end

fprintf('\n表 2  频谱泄露占比（信号频率 ±5 Hz 以外的能量 / 总能量）\n');
fprintf('------------------------------------------------------------\n');
fprintf('%10s  %16s  %16s\n', 'Freq / Hz', 'Rect / %', 'Hamming / %');
fprintf('------------------------------------------------------------\n');
for k = 1:2
    fprintf('%10.1f  %16.6f  %16.6f\n', leakFreqList(k), ...
        100 * leakRectRatio(k), 100 * leakHammingRatio(k));
end
fprintf('------------------------------------------------------------\n');

figLeak = figure('Name', 'Spectral Leakage', 'Color', 'w', 'Position', figTall);
tiledlayout(2, 1, 'TileSpacing', 'loose', 'Padding', 'compact');

leakTitles = {'(a) 50 Hz：1 s 内恰好 50 个整周期', '(b) 50.5 Hz：非整周期'};
for k = 1:2
    nexttile;
    % 下限取 -100 dB，低于此值的只是数值误差
    plot(freqAxisSingle, max(20*log10(max(leakRectAmp(k, :), 1e-10)), -100), ...
        'Color', colorMuted, 'LineWidth', lineMain);
    hold on;
    plot(freqAxisSingle, max(20*log10(max(leakHammingAmp(k, :), 1e-10)), -100), ...
        'Color', colorAqua, 'LineWidth', lineMain);
    grid on;
    if k == 2
        xlabel('频率 f / Hz');
    end
    ylabel('幅值 / dB');
    title(leakTitles{k});
    lg = legend({'矩形窗', 'Hamming 窗'}, 'Location', 'northeast');
    styleLegend(lg);
    xlim([0 200]);
    ylim([-105 10]);
    styleAxes(gca);
end


%% 4. 实验三：滤波后信号的相位谱

causalFFT = fft(filteredCausal);
zeroFFT = fft(filteredSignal);
cleanFFT = fft(cleanSignal);
causalPhaseSingle = angle(causalFFT(1:N_single)) * 180/pi;
filteredPhaseSingle = angle(zeroFFT(1:N_single)) * 180/pi;
cleanPhaseSingle = angle(cleanFFT(1:N_single)) * 180/pi;

[f0Dist, f0Idx] = min(abs(freqAxisSingle - f0));
phaseClean = cleanPhaseSingle(f0Idx);
phaseCausal = causalPhaseSingle(f0Idx);
phaseZero = filteredPhaseSingle(f0Idx);

% 相位差换算到 -180° ~ 180°
% 仅在滞后小于 180° 时等于真实滞后
shiftCausal = mod(phaseCausal - phaseClean + 180, 360) - 180;
shiftZero = mod(phaseZero - phaseClean + 180, 360) - 180;

fprintf('\n表 3  %.0f Hz 处的相位 / °\n', f0);
fprintf('------------------------------------------------------------\n');
fprintf('%10.2f  %10s    %s\n', phaseClean, '-', '原始信号');
fprintf('%10.2f  %10.2f    %s\n', phaseCausal, shiftCausal, '因果滤波（第二列为相对原始信号的相位差）');
fprintf('%10.2f  %10.2f    %s\n', phaseZero, shiftZero, '零相位滤波');
fprintf('------------------------------------------------------------\n');

figPhaseOut = figure('Name', 'Filtered Phase', 'Color', 'w', 'Position', figTall);
tiledlayout(2, 1, 'TileSpacing', 'loose', 'Padding', 'compact');

phaseRows = [causalPhaseSingle; filteredPhaseSingle];
phaseColors = [colorOrange; colorBlue];
phaseShifts = [shiftCausal shiftZero];
phaseTitles = {'(a) 因果滤波输出的相位谱', '(b) 零相位滤波输出的相位谱'};
for k = 1:2
    nexttile;
    plot(freqAxisSingle, phaseRows(k, :), '.', 'Color', colorGray, 'MarkerSize', 5);
    hold on;
    plot(f0, phaseClean, 'o', 'Color', colorInk, 'LineWidth', 1.5, 'MarkerSize', 10);
    plot(f0, phaseRows(k, f0Idx), 'o', 'Color', phaseColors(k, :), ...
        'MarkerFaceColor', phaseColors(k, :), 'MarkerSize', 6);
    grid on;
    if k == 2
        xlabel('频率 f / Hz');
    end
    ylabel('相位 / °');
    title(sprintf('%s（%.0f Hz 处相位差 %.1f°）', phaseTitles{k}, f0, phaseShifts(k)));
    lg = legend({'各频点相位', '原始信号 50 Hz', '滤波后 50 Hz'}, ...
        'Location', 'northeast', 'NumColumns', 3);
    styleLegend(lg);
    xlim([0 Fs/2]);
    ylim([-200 280]);
    set(gca, 'YTick', -180:90:180);
    styleAxes(gca);
end


%% 5. 保存图片与结果

exportgraphics(figNoise, 'figures/supplement/supplement_noise_level.png', 'Resolution', exportDPI);
exportgraphics(figLeak, 'figures/supplement/supplement_leakage.png', 'Resolution', exportDPI);
exportgraphics(figPhaseOut, 'figures/supplement/supplement_filtered_phase.png', 'Resolution', exportDPI);

save('data/supplement_results.mat', ...
    'noiseList', ...
    'numTrials', ...
    'snrInTrials', ...
    'snrOutTrials', ...
    'noiseSnrIn', ...
    'noiseSnrOut', ...
    'noiseSnrStd', ...
    'noiseSnrGain', ...
    'leakFreqList', ...
    'leakRectAmp', ...
    'leakHammingAmp', ...
    'leakRectRatio', ...
    'leakHammingRatio', ...
    'causalPhaseSingle', ...
    'filteredPhaseSingle', ...
    'shiftCausal', ...
    'shiftZero');

fprintf('\n图片已保存至：figures/supplement/\n');
fprintf('结果已保存至：data/supplement_results.mat\n');
fprintf('========================================\n');
fprintf('补充实验完成\n');
fprintf('========================================\n');
