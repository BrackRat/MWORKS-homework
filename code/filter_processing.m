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

figResponse = figure('Name', 'Filter Frequency Response');

subplot(2,1,1);
plot(responseFreq, responseMagDB, 'b', 'LineWidth', 1);
grid on;
xlabel('Frequency / Hz');
ylabel('Gain / dB');
title(sprintf('Butterworth Lowpass: Order %d, Cutoff %.0f Hz', filterOrder, cutoffFreq));
xlim([0 Fs/2]);
ylim([-100 5]);

subplot(2,1,2);
plot(responseFreq, responsePhase, 'b', 'LineWidth', 1);
grid on;
xlabel('Frequency / Hz');
ylabel('Phase / degree');
title('Phase Response');
xlim([0 Fs/2]);


%% 8. 绘制滤波前后时域对比图

figTime = figure('Name', 'Filter Time Domain');

subplot(3,1,1);
plot(t, noisySignal, 'Color', [0.65 0.65 0.65]);
hold on;
plot(t, cleanSignal, 'k', 'LineWidth', 1);
grid on;
xlabel('Time / s');
ylabel('Amplitude');
title('Noisy Signal vs Original Signal');
legend('Noisy', 'Clean');
xlim([0 0.2]);

subplot(3,1,2);
plot(t, filteredCausal, 'b', 'LineWidth', 1);
hold on;
plot(t, cleanSignal, 'k--');
grid on;
xlabel('Time / s');
ylabel('Amplitude');
title('Causal Filter (filter): Phase Delay');
legend('Filtered', 'Clean');
xlim([0 0.2]);

subplot(3,1,3);
plot(t, filteredSignal, 'r', 'LineWidth', 1);
hold on;
plot(t, cleanSignal, 'k--');
grid on;
xlabel('Time / s');
ylabel('Amplitude');
title('Zero-Phase Filter (filtfilt)');
legend('Filtered', 'Clean');
xlim([0 0.2]);


%% 9. 绘制滤波前后频谱对比图

figSpectrum = figure('Name', 'Filter Spectrum');

subplot(2,1,1);
plot(freqAxisSingle, noisyAmpSingle, 'Color', [0.65 0.65 0.65]);
hold on;
plot(freqAxisSingle, filteredAmpSingle, 'r', 'LineWidth', 1);
grid on;
xlabel('Frequency / Hz');
ylabel('Amplitude');
title('Single-Sided Amplitude Spectrum: Before vs After Filtering');
legend('Before (Noisy)', 'After (filtfilt)');
xlim([0 Fs/2]);

subplot(2,1,2);
plot(freqAxisSingle, 20*log10(max(noisyAmpSingle, 1e-10)), 'Color', [0.65 0.65 0.65]);
hold on;
plot(freqAxisSingle, 20*log10(max(causalAmpSingle, 1e-10)), 'b');
plot(freqAxisSingle, 20*log10(max(filteredAmpSingle, 1e-10)), 'r');
grid on;
xlabel('Frequency / Hz');
ylabel('Amplitude / dB');
title('Spectrum in dB');
legend('Before (Noisy)', 'Causal (filter)', 'Zero-Phase (filtfilt)', 'Location', 'southeast');
xlim([0 Fs/2]);
ylim([-100 5]);


%% 10. 保存所有图片

saveas(figResponse, 'figures/filter/filter_frequency_response.png');
saveas(figTime, 'figures/filter/filter_time_comparison.png');
saveas(figSpectrum, 'figures/filter/filter_spectrum_comparison.png');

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
