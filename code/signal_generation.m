%% =========================================================
% 01
% signal_generation.m
% 功能：
% 1. 生成原始正弦信号
% 2. 生成高斯白噪声
% 3. 得到含噪正弦信号
% 4. 绘制时域波形
% 5. 保存实验数据，供FFT与滤波模块使用
% ==========================================================

%% 自动加载统一实验参数
config;

%% 1. 基本参数

Ts = 1 / Fs;                         % 采样周期
N = round(Fs * duration);            % 总采样点数
t = (0:N-1) * Ts;                    % 时间序列


%% 2. 生成原始正弦信号

cleanSignal = A * sin(2*pi*f0*t);


%% 3. 生成高斯白噪声

% 固定随机数种子，保证每次运行得到相同噪声
rng(seed);

noise = noiseAmp * randn(size(t));


%% 4. 得到含噪正弦信号

noisySignal = cleanSignal + noise;


%% 5. 计算基本参数

signalPower = mean(cleanSignal.^2);
noisePower = mean(noise.^2);

snrBefore = 10 * log10(signalPower / noisePower);


%% 6. 输出实验参数

fprintf('========================================\n');
fprintf('含噪正弦信号生成完成\n');
fprintf('========================================\n');

fprintf('采样频率 Fs       = %.0f Hz\n', Fs);
fprintf('采样周期 Ts       = %.6f s\n', Ts);
fprintf('采样点数 N        = %d\n', N);
fprintf('信号频率 f0       = %.0f Hz\n', f0);
fprintf('信号幅值 A        = %.2f\n', A);
fprintf('噪声强度          = %.2f\n', noiseAmp);
fprintf('滤波前 SNR        = %.2f dB\n', snrBefore);

fprintf('========================================\n');


%% 7. 绘制时域波形

fig1 = figure;

plot_style;
set(fig1, 'Color', 'w', 'Position', figWide);
tiledlayout(3, 1, 'TileSpacing', 'loose', 'Padding', 'compact');

nexttile;
plot(t, cleanSignal, 'Color', colorInk, 'LineWidth', lineMain);
grid on;
ylabel('幅值');
title(sprintf('(a) 原始正弦信号（f0 = %.0f Hz，A = %.0f）', f0, A));
xlim([0 0.2]);
ylim([-1.3 1.3]);
styleAxes(gca);

nexttile;
plot(t, noise, 'Color', colorMuted, 'LineWidth', lineThin);
grid on;
ylabel('幅值');
title(sprintf('(b) 高斯白噪声（标准差 %.1f）', noiseAmp));
xlim([0 0.2]);
styleAxes(gca);

nexttile;
plot(t, noisySignal, 'Color', colorGray, 'LineWidth', lineThin);
hold on;
plot(t, cleanSignal, '--', 'Color', colorInk, 'LineWidth', lineThin);
grid on;
xlabel('时间 t / s');
ylabel('幅值');
title(sprintf('(c) 含噪正弦信号（SNR = %.2f dB）', snrBefore));
lg = legend({'含噪信号', '原始信号'}, 'Location', 'northeast', 'NumColumns', 2);
styleLegend(lg);
xlim([0 0.2]);
ylim([-2.2 3.0]);
set(gca, 'YTick', [-2 -1 0 1 2]);
styleAxes(gca);


%% 8. 建立数据与图片文件夹

if ~exist('data', 'dir')
    mkdir('data');
end

if ~exist('figures', 'dir')
    mkdir('figures');
end

if ~exist('figures/signal', 'dir')
    mkdir('figures/signal');
end


%% 9. 保存实验数据

save('data/signal_data.mat', ...
    'Fs', ...
    'Ts', ...
    'N', ...
    'duration', ...
    'f0', ...
    'A', ...
    'noiseAmp', ...
    'seed', ...
    't', ...
    'cleanSignal', ...
    'noise', ...
    'noisySignal', ...
    'signalPower', ...
    'noisePower', ...
    'snrBefore');


%% 10. 保存时域图片

exportgraphics(fig1, 'figures/signal/signal_time_domain.png', 'Resolution', exportDPI);


fprintf('\n信号数据已保存至：data/signal_data.mat\n');
fprintf('时域波形已保存至：figures/signal/signal_time_domain.png\n');
