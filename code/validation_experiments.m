%% =========================================================
% 07
% validation_experiments.m
% 功能：检验结论在更多条件下是否成立（对应中期报告表 5 的计划）
% 1. 输入字段检查，奇数长度频谱标定
% 2. 噪声类型：白噪声、有色噪声、窄带干扰
% 3. 记录长度对误差模型的影响
% 4. Welch 功率谱：滤波前后的高频噪声
% 5. 方案比较：配对差、6 阶 80 Hz、相位延迟与群延迟
% 6. 双频信号：延迟能否用一次平移补偿
% 说明：只读取已有数据，不修改 signal_data.mat 等共用文件
% ==========================================================

%% 1. 加载数据与输入检查

config;
load('data/signal_data.mat');
load('data/fft_results.mat', 'freqAxisSingle');
load('data/filter_results.mat', 'b', 'a', 'cutoffFreq', 'filteredSignal');
load('data/research_results.mat', 'hFir33');

fprintf('========================================\n');
fprintf('验证实验\n');
fprintf('========================================\n');

if length(cleanSignal) ~= N || length(noise) ~= N || length(noisySignal) ~= N || length(t) ~= N
    error('signal_data.mat 中各信号的长度与 N 不一致');
end
if max(abs(cleanSignal + noise - noisySignal)) > 1e-12
    error('含噪信号不等于原始信号加噪声');
end
if length(freqAxisSingle) ~= floor(N/2)+1 || abs(freqAxisSingle(2) - Fs/N) > 1e-9
    error('fft_results.mat 的频率轴与信号参数不一致');
end
fprintf('输入检查通过：长度、相加关系、频率轴一致\n');

if ~exist('figures/research', 'dir')
    mkdir('figures/research');
end

plot_style;
figPair = [100 100 680 330];          % 按报告版心设置，打印后文字约 8 磅

Ps = A^2 / 2;
w0 = 2*pi * f0 / Fs;
wGrid = 2*pi * (0:N-1) / N;
freqResp = @(bb, aa, w) (bb * exp(-1i*(0:length(bb)-1)'*w)) ./ (aa * exp(-1i*(0:length(aa)-1)'*w));

% 奇数长度：没有 Nyquist 点，除直流外所有点都要乘 2
oddN = 999;
oddFreq = 50 * Fs / oddN;             % 恰好落在频率格点上
oddSpec = abs(fft(A * sin(2*pi*oddFreq*(0:oddN-1)/Fs))) / oddN;
oddSpec = oddSpec(1:(oddN+1)/2);
oddSpec(2:end) = 2 * oddSpec(2:end);
oddPeak = max(oddSpec);
fprintf('奇数长度（%d 点）谱峰幅值：%.6f\n', oddN, oddPeak);


%% 2. 噪声类型

% 四种噪声的总功率都等于 noiseAmp^2，只是频率分布不同
numTrials = 100;
noiseNames = {'白噪声', '低频噪声', '高频噪声', '白噪声+150 Hz 干扰'};
rhoLow = 0.9;
rhoHigh = -0.6;
toneAmp = 0.3;
toneFreq = 150;
whitePart = noiseAmp^2 - toneAmp^2/2;

GZero = abs(freqResp(b, a, wGrid)).^2;
gZero = abs(freqResp(b, a, w0))^2;
toneGain = abs(freqResp(b, a, 2*pi*toneFreq/Fs))^2;
ampPart = Ps * (1-gZero)^2;

psdLow = (1-rhoLow^2) ./ abs(1 - rhoLow*exp(-1i*wGrid)).^2;
psdHigh = (1-rhoHigh^2) ./ abs(1 - rhoHigh*exp(-1i*wGrid)).^2;
residual = [noiseAmp^2*mean(GZero.^2), noiseAmp^2*mean(psdLow.*GZero.^2), ...
    noiseAmp^2*mean(psdHigh.*GZero.^2), whitePart*mean(GZero.^2) + toneAmp^2/2*toneGain^2];
colorModel = 10*log10(Ps ./ (ampPart + residual));

rng(seed + 1);
colorMse = zeros(numTrials, 4);
for k = 1:numTrials
    e = randn(1, N + 300);
    vLow = filter(sqrt(1-rhoLow^2), [1 -rhoLow], e);
    vHigh = filter(sqrt(1-rhoHigh^2), [1 -rhoHigh], e);
    tone = toneAmp * sin(2*pi*toneFreq*t + 2*pi*rand);
    bank = [noiseAmp*e(301:end); noiseAmp*vLow(301:end); noiseAmp*vHigh(301:end); ...
        sqrt(whitePart)*e(301:end) + tone];
    for j = 1:4
        yT = filtfilt(b, a, cleanSignal + bank(j, :));
        colorMse(k, j) = mean((yT - cleanSignal).^2);
    end
end
colorTrial = 10*log10(Ps ./ mean(colorMse, 1));

fprintf('\n表 1  不同噪声类型下的 SNR / dB（零相位滤波，噪声总功率相同）\n');
fprintf('%10s  %10s  %10s\n', 'Model', 'Trials', '');
for j = 1:4
    fprintf('%10.2f  %10.2f    %s\n', colorModel(j), colorTrial(j), noiseNames{j});
end


%% 3. 记录长度

lengthList = [100 200 300 500 1000 2000];   % 都是 50 Hz 的整周期
lengthTrials = 200;
lengthTrial = zeros(1, length(lengthList));
lengthEdge = zeros(1, length(lengthList));
for j = 1:length(lengthList)
    L = lengthList(j);
    xL = A * sin(w0 * (0:L-1));
    mseSum = 0;
    for k = 1:lengthTrials
        yT = filtfilt(b, a, xL + noiseAmp*randn(1, L));
        mseSum = mseSum + mean((yT - xL).^2);
    end
    lengthTrial(j) = 10*log10(Ps / (mseSum/lengthTrials));
end
lengthModel = colorModel(1);
fprintf('\n表 2  记录长度的影响（模型 %.2f dB）\n', lengthModel);
for j = 1:length(lengthList)
    fprintf('%8d 点  实验 %.2f dB，与模型相差 %.2f dB\n', lengthList(j), lengthTrial(j), lengthTrial(j) - lengthModel);
end


%% 4. Welch 功率谱

segLen = 250;                         % 频率间隔 4 Hz
hop = 125;
segWin = 0.54 - 0.46*cos(2*pi*(0:segLen-1)/(segLen-1));
numSeg = floor((N - segLen)/hop) + 1;
welchFreq = (0:segLen/2) * Fs/segLen;
psdNoisy = zeros(1, segLen/2+1);
psdOut = zeros(1, segLen/2+1);
for s = 1:numSeg
    idx = (s-1)*hop + (1:segLen);
    p1 = abs(fft(noisySignal(idx) .* segWin)).^2 / (Fs * sum(segWin.^2));
    p2 = abs(fft(filteredSignal(idx) .* segWin)).^2 / (Fs * sum(segWin.^2));
    psdNoisy = psdNoisy + p1(1:segLen/2+1) / numSeg;
    psdOut = psdOut + p2(1:segLen/2+1) / numSeg;
end
psdNoisy(2:end-1) = 2*psdNoisy(2:end-1);
psdOut(2:end-1) = 2*psdOut(2:end-1);
highBand = welchFreq >= 120;
highBefore = sum(psdNoisy(highBand)) * Fs/segLen;
highAfter = sum(psdOut(highBand)) * Fs/segLen;
highDrop = 10*log10(highBefore / highAfter);
fprintf('\nWelch 功率谱：120 Hz 以上功率 %.4f -> %.3e，下降 %.1f dB\n', highBefore, highAfter, highDrop);


%% 5. 方案比较

rng(seed);
noiseBank = randn(numTrials, N);      % 与 research_experiments 相同的噪声

% (1) 4 阶 80 Hz 与 6 阶 60 Hz 的配对差
[b6, a6] = butter(6, 60/(Fs/2));
pairDiff = zeros(1, numTrials);
for k = 1:numTrials
    z = cleanSignal + noiseAmp*noiseBank(k, :);
    pairDiff(k) = 10*log10(mean((filtfilt(b, a, z) - cleanSignal).^2) / mean((filtfilt(b6, a6, z) - cleanSignal).^2));
end
fprintf('\n配对差（6 阶 60 Hz 减 4 阶 80 Hz）：平均 %.3f dB，标准差 %.3f dB，6 阶较高 %d/%d\n', ...
    mean(pairDiff), std(pairDiff), sum(pairDiff > 0), numTrials);

% (2) 6 阶 80 Hz：漂移与延迟
altOrder = [4 6];
altDrift = zeros(2, 2);               % 行：阶数；列：50、55 Hz
altPhaseDelay = zeros(1, 2);
altGroupDelay = zeros(1, 2);
altAligned = zeros(1, 2);
altTrial = zeros(1, 2);
kSigned = [0:N/2-1, -N/2:-1];
innerIdx = 101:900;
for i = 1:2
    [bT, aT] = butter(altOrder(i), cutoffFreq/(Fs/2));
    HT = freqResp(bT, aT, wGrid);
    wP = linspace(0, w0*1.01, 1011);
    phP = unwrap(angle(freqResp(bT, aT, wP)));
    altPhaseDelay(i) = -phP(1001) / w0 / Fs * 1000;
    altGroupDelay(i) = -(phP(1002) - phP(1000)) / (wP(1002) - wP(1000)) / Fs * 1000;
    gT = abs(freqResp(bT, aT, w0));
    altAligned(i) = 10*log10(Ps / (Ps*(1-gT)^2 + noiseAmp^2*mean(abs(HT).^2)));
    for j = 1:2
        gD = abs(freqResp(bT, aT, 2*pi*(45+5*j)/Fs))^2;
        altDrift(i, j) = 10*log10(Ps / (Ps*(1-gD)^2 + noiseAmp^2*mean(abs(HT).^4)));
    end
    mseSum = 0;
    for k = 1:numTrials
        yT = filter(bT, aT, cleanSignal + noiseAmp*noiseBank(k, :));
        yT = real(ifft(fft(yT) .* exp(1i*2*pi*kSigned/N * altPhaseDelay(i)/1000*Fs)));
        mseSum = mseSum + mean((yT(innerIdx) - cleanSignal(innerIdx)).^2);
    end
    altTrial(i) = 10*log10(Ps / (mseSum/numTrials));
    fprintf('%d 阶 80 Hz：零相位 50/55 Hz %.2f/%.2f dB；单向相位延迟 %.2f ms，群延迟 %.2f ms，对齐后 模型 %.2f 实验 %.2f dB\n', ...
        altOrder(i), altDrift(i, 1), altDrift(i, 2), altPhaseDelay(i), altGroupDelay(i), altAligned(i), altTrial(i));
end

%% 6. 双频信号

% 20 Hz 与 50 Hz 都在通带内；不加噪声，只看波形能否对齐
twoTone = A*sin(2*pi*50*t) + 0.5*A*sin(2*pi*20*t);
shiftMs = 0:0.05:25;
toneSnr = zeros(2, length(shiftMs));
toneOut = [filter(b, a, twoTone); filter(hFir33, 1, twoTone)];
for i = 1:2
    specT = fft(toneOut(i, :));
    for j = 1:length(shiftMs)
        yT = real(ifft(specT .* exp(1i*2*pi*kSigned/N * shiftMs(j)/1000*Fs)));
        toneSnr(i, j) = 10*log10(mean(twoTone(innerIdx).^2) / mean((yT(innerIdx) - twoTone(innerIdx)).^2));
    end
end
[toneBest, toneIdx] = max(toneSnr, [], 2);
phase20 = -angle(freqResp(b, a, 2*pi*20/Fs)) / (2*pi*20) * 1000;
fprintf('\n双频信号（无噪声）：IIR 在 20/50 Hz 的相位延迟 %.2f/%.2f ms\n', phase20, altPhaseDelay(1));
fprintf('  最佳平移后 SNR：4 阶 IIR %.1f dB（%.2f ms），33 抽头 FIR %.1f dB（%.2f ms）\n', ...
    toneBest(1), shiftMs(toneIdx(1)), toneBest(2), shiftMs(toneIdx(2)));


%% 7. 绘图与保存

figValid = figure('Name', 'Validation', 'Color', 'w', 'Position', figPair);
tiledlayout(1, 2, 'TileSpacing', 'loose', 'Padding', 'compact');

nexttile;
snrInput = 10*log10(Ps/noiseAmp^2);
for j = 1:4
    fill([j-0.3 j+0.3 j+0.3 j-0.3], [0 0 colorTrial(j) colorTrial(j)], [0.72 0.82 0.96], 'EdgeColor', 'none');
    hold on;
    plot([j-0.36 j+0.36], [colorModel(j) colorModel(j)], 'Color', colorInk, 'LineWidth', 2);
    text(j, colorTrial(j)/2, sprintf('%.1f', colorTrial(j)), 'HorizontalAlignment', 'center', ...
        'FontName', fontName, 'FontSize', legendFontSize, 'Color', colorInk);
end
plot([0.4 4.6], [snrInput snrInput], '--', 'Color', colorOrange, 'LineWidth', 1.2);
text(0.55, 21.6, '蓝柱：实验　黑线：模型　虚线：滤波前', 'FontName', fontName, 'FontSize', legendFontSize, 'Color', colorAxis);
grid on;
ylabel('SNR / dB');
title('(a) 噪声类型');
xlim([0.4 4.6]);
ylim([0 24]);
xticks([1 2 3 4]);
xticklabels({'白噪声', '低频', '高频', '含干扰'});
styleAxes(gca);

nexttile;
plot([0 2100], [lengthModel lengthModel], 'Color', colorInk, 'LineWidth', lineMain);
hold on;
plot(lengthList, lengthTrial, '-o', 'Color', colorBlue, 'MarkerFaceColor', [1 1 1], 'LineWidth', lineMain, 'MarkerSize', 6);
grid on;
xlabel('记录长度 / 点');
ylabel('平均 SNR / dB');
title('(b) 记录长度');
lg = legend({'模型（忽略端点）', '随机实验'}, 'Location', 'southeast');
styleLegend(lg);
xlim([0 2100]);
ylim([12.2 13.6]);
styleAxes(gca);

exportgraphics(figValid, 'figures/research/research_validation.png', 'Resolution', exportDPI);

save('data/validation_results.mat', ...
    'oddPeak', 'colorModel', 'colorTrial', 'lengthList', 'lengthTrial', 'lengthModel', ...
    'welchFreq', 'psdNoisy', 'psdOut', 'highBefore', 'highAfter', 'highDrop', ...
    'pairDiff', 'altOrder', 'altDrift', 'altPhaseDelay', 'altGroupDelay', 'altAligned', 'altTrial', ...
    'shiftMs', 'toneSnr', 'toneBest', 'phase20');

fprintf('\n图片已保存至：figures/research/research_validation.png\n');
fprintf('结果已保存至：data/validation_results.mat\n');
