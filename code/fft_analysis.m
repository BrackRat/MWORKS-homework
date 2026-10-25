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

figAmp = figure('Name', 'Amplitude Spectrum');

subplot(3,1,1);
plot(freqAxisSingle, cleanAmpSingle, 'b', 'LineWidth', 1);
grid on;
xlabel('Frequency / Hz');
ylabel('Amplitude');
title('Clean Sine Signal - Single-Sided Amplitude Spectrum');
xlim([0 Fs/2]);

subplot(3,1,2);
plot(freqAxisSingle, noisyAmpSingle, 'r', 'LineWidth', 1);
grid on;
xlabel('Frequency / Hz');
ylabel('Amplitude');
title('Noisy Sine Signal - Single-Sided Amplitude Spectrum');
xlim([0 Fs/2]);

subplot(3,1,3);
plot(freqAxisSingle, noisyAmpSingle, 'r', 'LineWidth', 0.8);
hold on;
plot(freqAxisSingle, windowedAmpSingle, 'g', 'LineWidth', 1);
grid on;
xlabel('Frequency / Hz');
ylabel('Amplitude');
title('Noisy Signal: Rectangular vs Hamming Window');
legend('No Window (Rectangular)', 'Hamming Window');
xlim([0 Fs/2]);


%% 9. 绘制局部放大图（聚焦主频区域）

figAmpZoom = figure('Name', 'Amplitude Spectrum - Zoom');

subplot(2,1,1);
plot(freqAxisSingle, noisyAmpSingle, 'r', 'LineWidth', 1);
grid on;
xlabel('Frequency / Hz');
ylabel('Amplitude');
title('Noisy Signal - Spectrum near f_0 = 50 Hz');
xlim([20 80]);

subplot(2,1,2);
plot(freqAxisSingle, noisyAmpSingle, 'r', 'LineWidth', 0.8);
hold on;
plot(freqAxisSingle, windowedAmpSingle, 'g', 'LineWidth', 1);
grid on;
xlabel('Frequency / Hz');
ylabel('Amplitude');
title('Noisy Signal: Rectangular vs Hamming (Zoom)');
legend('Rectangular Window', 'Hamming Window');
xlim([20 80]);


%% 10. 绘制相频特性曲线

figPhase = figure('Name', 'Phase Spectrum');

subplot(2,1,1);
plot(freqAxisSingle, cleanPhaseSingle * 180/pi, 'b', 'LineWidth', 1);
grid on;
xlabel('Frequency / Hz');
ylabel('Phase / \circ');
title('Clean Signal - Single-Sided Phase Spectrum');
xlim([0 Fs/2]);

subplot(2,1,2);
plot(freqAxisSingle, noisyPhaseSingle * 180/pi, 'r', 'LineWidth', 1);
grid on;
xlabel('Frequency / Hz');
ylabel('Phase / \circ');
title('Noisy Signal - Single-Sided Phase Spectrum');
xlim([0 Fs/2]);


%% 11. 绘制加窗前后时域对比图

figWindow = figure('Name', 'Windowing Effect');

subplot(3,1,1);
plot(t, noisySignal, 'r', 'LineWidth', 0.8);
grid on;
xlabel('Time / s');
ylabel('Amplitude');
title('Noisy Signal - Rectangular Window (No Windowing)');
xlim([0 0.2]);

subplot(3,1,2);
plot(t, hammingWin, 'k', 'LineWidth', 1);
grid on;
xlabel('Time / s');
ylabel('Window Value');
title('Hamming Window');

subplot(3,1,3);
plot(t, noisyWindowed, 'g', 'LineWidth', 0.8);
grid on;
xlabel('Time / s');
ylabel('Amplitude');
title('Noisy Signal - Hamming Windowed');
xlim([0 0.2]);


%% 12. 保存所有图片

saveas(figAmp, 'figures/spectrum/spectrum_amplitude.png');
saveas(figAmpZoom, 'figures/spectrum/spectrum_amplitude_zoom.png');
saveas(figPhase, 'figures/spectrum/spectrum_phase.png');
saveas(figWindow, 'figures/spectrum/spectrum_windowing.png');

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
