%% =========================================================
% 06
% research_experiments.m
% 功能：围绕“滤波后的误差从哪里来”开展的研究型实验
% 1. 误差分解：幅度失真、相位错位、残余噪声，以及延迟补偿
% 2. 用误差模型预测 SNR 与最佳截止频率，并用随机实验检验
% 3. 信号频率漂移时的稳健性
% 4. FIR 与 IIR 的延迟—降噪权衡
% 说明：只读取已有数据，不修改 signal_data.mat 等共用文件
%
% 误差模型（G 为滤波器在各频率的响应，g、phi 为 f0 处的幅度与相位）：
%   MSE = Ps*(1-g)^2 + Ps*2*g*(1-cos(phi)) + sigma^2 * mean(|G|^2)
%          幅度失真        相位错位              残余噪声
% ==========================================================

%% 1. 加载数据与公共量

config;
load('data/signal_data.mat');
load('data/filter_results.mat', 'b', 'a', 'filterOrder', 'cutoffFreq', 'filteredSignal', 'filteredCausal');
% filterOrder、cutoffFreq 取自滤波结果，避免与 b、a 不一致

fprintf('========================================\n');
fprintf('研究实验：滤波误差的来源\n');
fprintf('========================================\n');

if ~exist('figures/research', 'dir')
    mkdir('figures/research');
end

plot_style;
figPair = [100 100 680 330];          % 按报告版心设置，打印后文字约 8 磅
figTall = [100 100 680 430];

Ps = A^2 / 2;                         % 正弦信号的理论功率
wGrid = 2*pi * (0:N-1) / N;           % 整个频率圆上的均匀格点
w0 = 2*pi * f0 / Fs;


%% 2. 程序正确性检查

% (1) 帕塞瓦尔定理：时域能量与频域能量相等
noisySpec = fft(noisySignal);
checkParseval = abs(sum(noisySignal.^2) - sum(abs(noisySpec).^2)/N) / sum(noisySignal.^2);

% (2) 按差分方程逐点计算，与 filter 函数比较
manualOut = zeros(1, N);
for n = 1:N
    acc = 0;
    for k = 1:length(b)
        if n-k+1 >= 1
            acc = acc + b(k) * noisySignal(n-k+1);
        end
    end
    for k = 2:length(a)
        if n-k+1 >= 1
            acc = acc - a(k) * manualOut(n-k+1);
        end
    end
    manualOut(n) = acc;
end
checkDifference = max(abs(manualOut - filteredCausal));

% (3) 叠加性：分别滤波再相加，与直接滤波比较
checkSuperposition = max(abs(filtfilt(b, a, cleanSignal) + filtfilt(b, a, noise) - filteredSignal));

% (4) 截止频率处的增益
wCut = 2*pi * cutoffFreq / Fs;
cutGain = 20*log10(abs(sum(b .* exp(-1i*wCut*(0:length(b)-1))) / sum(a .* exp(-1i*wCut*(0:length(a)-1)))));

fprintf('\n程序检查\n');
fprintf('  帕塞瓦尔定理相对误差       %.2e\n', checkParseval);
fprintf('  差分方程与 filter 最大差   %.2e\n', checkDifference);
fprintf('  叠加性最大差               %.2e\n', checkSuperposition);
fprintf('  截止频率处增益             %.4f dB\n', cutGain);


%% 3. 实验一：误差分解与延迟补偿

% 线性系统满足叠加性：输出误差 = (纯净分量的失真) + (滤波后的噪声)
H0 = sum(b .* exp(-1i*w0*(0:length(b)-1))) / sum(a .* exp(-1i*w0*(0:length(a)-1)));
HGrid = (b * exp(-1i*(0:length(b)-1)'*wGrid)) ./ (a * exp(-1i*(0:length(a)-1)'*wGrid));

gCausal = abs(H0);
wPath = linspace(0, w0, 200);         % 从 0 Hz 起展开相位，滞后超过 180° 时也正确
phasePath = unwrap(angle((b * exp(-1i*(0:length(b)-1)'*wPath)) ./ (a * exp(-1i*(0:length(a)-1)'*wPath))));
phiCausal = phasePath(end);
gZero = abs(H0)^2;

budgetTheory = zeros(2, 3);           % 行：因果、零相位；列：幅度、相位、噪声
budgetTheory(1, :) = [Ps*(1-gCausal)^2, Ps*2*gCausal*(1-cos(phiCausal)), noiseAmp^2*mean(abs(HGrid).^2)];
budgetTheory(2, :) = [Ps*(1-gZero)^2, 0, noiseAmp^2*mean(abs(HGrid).^4)];

% 共用数据上的实测：分别对纯净分量和噪声滤波
causalDistMse = mean((filter(b, a, cleanSignal) - cleanSignal).^2);
causalNoiseMse = mean(filter(b, a, noise).^2);
zeroDistMse = mean((filtfilt(b, a, cleanSignal) - cleanSignal).^2);
zeroNoiseMse = mean(filtfilt(b, a, noise).^2);
causalTotalMse = mean((filteredCausal - cleanSignal).^2);
zeroTotalMse = mean((filteredSignal - cleanSignal).^2);

fprintf('\n表 1  误差分解（MSE）\n');
fprintf('----------------------------------------------------------------\n');
fprintf('%10s  %10s  %10s  %10s    %s\n', 'Amp', 'Phase', 'Noise', 'Total', '方案');
fprintf('----------------------------------------------------------------\n');
fprintf('%10.5f  %10.5f  %10.5f  %10.5f    %s\n', budgetTheory(1, :), sum(budgetTheory(1, :)), '因果滤波（模型）');
fprintf('%22.5f  %10.5f  %10.5f    %s\n', causalDistMse, causalNoiseMse, causalTotalMse, '因果滤波（实测，前两项合并）');
fprintf('%10.5f  %10.5f  %10.5f  %10.5f    %s\n', budgetTheory(2, :), sum(budgetTheory(2, :)), '零相位滤波（模型）');
fprintf('%22.5f  %10.5f  %10.5f    %s\n', zeroDistMse, zeroNoiseMse, zeroTotalMse, '零相位滤波（实测，前两项合并）');
fprintf('----------------------------------------------------------------\n');

% 延迟补偿：把因果输出整体提前 tau，观察 SNR 如何变化
% 前提：N = 1000（偶数）。用 FFT 相移实现非整数点平移；只评价中间 800 点，避开开头瞬态与首尾环绕
lagMs = 0:0.1:20;
innerIdx = 101:900;
kSigned = [0:N/2-1, -N/2:-1];
causalSpec = fft(filteredCausal);
snrLag = zeros(1, length(lagMs));
for k = 1:length(lagMs)
    shiftVec = exp(1i*2*pi*kSigned/N * (lagMs(k)/1000*Fs));
    shifted = real(ifft(causalSpec .* shiftVec));
    snrLag(k) = 10*log10(mean(cleanSignal(innerIdx).^2) / mean((shifted(innerIdx) - cleanSignal(innerIdx)).^2));
end
[bestLagSnr, bestLagIdx] = max(snrLag);
bestLagMs = lagMs(bestLagIdx);
predictedLagMs = -phiCausal / (2*pi*f0) * 1000;
snrNoisyInner = 10*log10(mean(cleanSignal(innerIdx).^2) / mean(noise(innerIdx).^2));
snrZeroInner = 10*log10(mean(cleanSignal(innerIdx).^2) / mean((filteredSignal(innerIdx) - cleanSignal(innerIdx)).^2));

fprintf('延迟补偿：模型预测 %.2f ms，实测最佳 %.1f ms\n', predictedLagMs, bestLagMs);
fprintf('  中间 800 点 SNR：含噪 %.2f，未补偿 %.2f，补偿后 %.2f，零相位 %.2f dB\n', ...
    snrNoisyInner, snrLag(1), bestLagSnr, snrZeroInner);

figBudget = figure('Name', 'Error Budget', 'Color', 'w', 'Position', figPair);
tiledlayout(1, 2, 'TileSpacing', 'loose', 'Padding', 'compact');

nexttile;
barColors = [colorMuted; colorOrange; colorGray];
budgetPlot = [0 0 noiseAmp^2; budgetTheory];
for r = 1:3
    baseY = 0;
    for c = 1:3
        topY = baseY + budgetPlot(r, c);
        fill([r-0.3 r+0.3 r+0.3 r-0.3], [baseY baseY topY topY], barColors(c, :), 'EdgeColor', 'none');
        hold on;
        baseY = topY;
    end
    text(r, baseY + 0.05, sprintf('%.3f', baseY), 'HorizontalAlignment', 'center', ...
        'FontName', fontName, 'FontSize', fontSize, 'Color', colorAxis);
end
text(2.36, 0.6, '相位错位', 'FontName', fontName, 'FontSize', fontSize, 'Color', colorOrange);
text(1, 0.32, '全部为噪声', 'HorizontalAlignment', 'center', 'FontName', fontName, 'FontSize', fontSize, 'Color', colorMuted);
text(2.36, 1.155, '残余噪声', 'FontName', fontName, 'FontSize', fontSize, 'Color', colorMuted);
grid on;
ylabel('MSE');
title('(a) 误差的组成（模型）');
xlim([0.4 3.6]);
ylim([0 1.4]);
xticks([1 2 3]);
xticklabels({'滤波前', '因果滤波', '零相位滤波'});
styleAxes(gca);

nexttile;
plot(lagMs, snrLag, 'Color', colorOrange, 'LineWidth', 1.8);
hold on;
plot([0 20], [snrNoisyInner snrNoisyInner], '--', 'Color', colorMuted, 'LineWidth', lineThin);
plot([0 20], [snrZeroInner snrZeroInner], '--', 'Color', colorBlue, 'LineWidth', lineThin);
plot(bestLagMs, bestLagSnr, 'o', 'Color', colorOrange, 'MarkerFaceColor', colorOrange, 'MarkerSize', 7);
text(bestLagMs + 0.9, bestLagSnr - 1.2, sprintf('%.1f ms，%.2f dB', bestLagMs, bestLagSnr), ...
    'FontName', fontName, 'FontSize', legendFontSize, 'Color', colorOrange);
grid on;
xlabel('补偿的延迟 / ms');
ylabel('SNR / dB');
title('(b) 把因果输出提前后的 SNR');
lg = legend({'因果滤波', '滤波前', '零相位滤波'}, 'Location', 'northeast');
styleLegend(lg);
xlim([0 20]);
ylim([-10 26]);
styleAxes(gca);


%% 4. 实验二：模型预测与随机实验

orderList = [2 4 6];
cutoffFine = 52:1:160;
cutoffTest = [55 60 65 70 80 90 100 120 140 160];
numTrials = 100;

rng(seed);
noiseBank = randn(numTrials, N);      % 所有方案共用同一批噪声，做配对比较

snrModel = zeros(3, length(cutoffFine));
snrTrialMean = zeros(3, length(cutoffTest));
snrTrialStd = zeros(3, length(cutoffTest));
modelAtTest = zeros(3, length(cutoffTest));

for i = 1:3
    for j = 1:length(cutoffFine)
        [bT, aT] = butter(orderList(i), cutoffFine(j) / (Fs/2));
        nT = 0:length(bT)-1;
        GT = abs((bT * exp(-1i*nT'*wGrid)) ./ (aT * exp(-1i*nT'*wGrid))).^2;
        g0 = abs(sum(bT .* exp(-1i*w0*nT)) / sum(aT .* exp(-1i*w0*nT)))^2;
        snrModel(i, j) = 10*log10(Ps / (Ps*(1-g0)^2 + noiseAmp^2*mean(GT.^2)));
    end
    for j = 1:length(cutoffTest)
        [bT, aT] = butter(orderList(i), cutoffTest(j) / (Fs/2));
        trialSnr = zeros(1, numTrials);
        for k = 1:numTrials
            yT = filtfilt(bT, aT, cleanSignal + noiseAmp*noiseBank(k, :));
            trialSnr(k) = 10*log10(Ps / mean((yT - cleanSignal).^2));
        end
        snrTrialMean(i, j) = mean(trialSnr);
        snrTrialStd(i, j) = std(trialSnr);
        modelAtTest(i, j) = snrModel(i, cutoffFine == cutoffTest(j));
    end
end

% 模型假设稳态，filtfilt 在首尾边界的误差略大，因此实验均值会略低于模型
% snrTrialMean 是各次 dB 的平均；与“平均 MSE 再取 dB”约差 0.03 dB
modelGap = snrTrialMean - modelAtTest;
fprintf('\n表 2  模型与 %d 次随机实验的 SNR / dB\n', numTrials);
fprintf('----------------------------------------------------------------\n');
fprintf('%6s  %8s  %10s  %10s  %8s\n', 'Order', 'fc / Hz', 'Model', 'Trials', 'Std');
for i = 1:3
    for j = 1:length(cutoffTest)
        fprintf('%6d  %8.0f  %10.2f  %10.2f  %8.2f\n', orderList(i), cutoffTest(j), ...
            modelAtTest(i, j), snrTrialMean(i, j), snrTrialStd(i, j));
    end
end
fprintf('----------------------------------------------------------------\n');
fprintf('模型与实验均值之差：平均 %.3f dB，最大绝对值 %.3f dB\n', mean(modelGap(:)), max(abs(modelGap(:))));
for i = 1:3
    [peakSnr, peakIdx] = max(snrModel(i, :));
    fprintf('模型最佳截止频率：%d 阶 %.0f Hz，SNR %.2f dB\n', orderList(i), cutoffFine(peakIdx), peakSnr);
end

% 噪声强度改变时，4 阶滤波器的最佳截止频率
sigmaList = [0.05 0.1 0.2 0.3 0.4 0.6 0.8 1.0];
gain4 = zeros(1, length(cutoffFine));
eta4 = zeros(1, length(cutoffFine));
for j = 1:length(cutoffFine)
    [bT, aT] = butter(4, cutoffFine(j) / (Fs/2));
    nT = 0:length(bT)-1;
    GT = abs((bT * exp(-1i*nT'*wGrid)) ./ (aT * exp(-1i*nT'*wGrid))).^2;
    eta4(j) = mean(GT.^2);
    gain4(j) = abs(sum(bT .* exp(-1i*w0*nT)) / sum(aT .* exp(-1i*w0*nT)))^2;
end
cutoffTry = 54:3:120;
bestCutoffModel = zeros(1, length(sigmaList));
bestCutoffTrial = zeros(1, length(sigmaList));
trialMse = zeros(length(sigmaList), length(cutoffTry));
for j = 1:length(cutoffTry)
    [bT, aT] = butter(4, cutoffTry(j) / (Fs/2));
    cleanErr = filtfilt(bT, aT, cleanSignal) - cleanSignal;
    for k = 1:40
        noiseOut = filtfilt(bT, aT, noiseBank(k, :));
        for s = 1:length(sigmaList)
            trialMse(s, j) = trialMse(s, j) + mean((cleanErr + sigmaList(s)*noiseOut).^2) / 40;
        end
    end
end
for s = 1:length(sigmaList)
    [minVal, minIdx] = min(Ps*(1-gain4).^2 + sigmaList(s)^2*eta4);
    bestCutoffModel(s) = cutoffFine(minIdx);
    [minVal, minIdx] = min(trialMse(s, :));
    bestCutoffTrial(s) = cutoffTry(minIdx);
end
fprintf('\n表 3  4 阶滤波器的最佳截止频率 / Hz\n');
fprintf('%8s  %8s  %8s\n', 'Sigma', 'Model', 'Trials');
for s = 1:length(sigmaList)
    fprintf('%8.2f  %8.0f  %8.0f\n', sigmaList(s), bestCutoffModel(s), bestCutoffTrial(s));
end

figModel = figure('Name', 'Model Prediction', 'Color', 'w', 'Position', figPair);
tiledlayout(1, 2, 'TileSpacing', 'loose', 'Padding', 'compact');
orderColors = colorRamp([28 46 64], :);

nexttile;
for i = 1:3
    plot(cutoffFine, snrModel(i, :), 'Color', orderColors(i, :), 'LineWidth', 1.8);
    hold on;
end
for i = 1:3
    plot(cutoffTest, snrTrialMean(i, :), 'o', 'Color', orderColors(i, :), ...
        'MarkerFaceColor', [1 1 1], 'LineWidth', 1.3, 'MarkerSize', 6);
end
grid on;
xlabel('截止频率 / Hz');
ylabel('平均 SNR / dB');
title('(a) SNR 随截止频率的变化');
lg = legend({'2 阶', '4 阶', '6 阶'}, 'Location', 'southeast');
styleLegend(lg);
xlim([50 165]);
ylim([4 16]);
styleAxes(gca);

nexttile;
plot(sigmaList, bestCutoffModel, 'Color', colorBlue, 'LineWidth', 1.8);
hold on;
plot(sigmaList, bestCutoffTrial, 'o', 'Color', colorBlue, 'MarkerFaceColor', [1 1 1], ...
    'LineWidth', 1.3, 'MarkerSize', 6);
plot(noiseAmp, cutoffFreq, 'p', 'Color', colorOrange, 'MarkerFaceColor', colorOrange, 'MarkerSize', 11);
grid on;
xlabel('噪声标准差');
ylabel('最佳截止频率 / Hz');
title('(b) 最佳截止频率随噪声的变化');
lg = legend({'模型预测', '随机实验', '本实验参数'}, 'Location', 'northeast');
styleLegend(lg);
xlim([0 1.05]);
ylim([50 130]);
styleAxes(gca);


%% 5. 实验三：信号频率漂移

driftFreq = 40:0.5:70;
driftTest = 40:5:70;
driftOrder = [4 6];
driftCutoff = [80 60];
driftModel = zeros(2, length(driftFreq));
driftTrial = zeros(2, length(driftTest));

for i = 1:2
    [bT, aT] = butter(driftOrder(i), driftCutoff(i) / (Fs/2));
    nT = 0:length(bT)-1;
    GT = abs((bT * exp(-1i*nT'*wGrid)) ./ (aT * exp(-1i*nT'*wGrid))).^2;
    wD = 2*pi * driftFreq / Fs;
    gD = abs((bT * exp(-1i*nT'*wD)) ./ (aT * exp(-1i*nT'*wD))).^2;
    driftModel(i, :) = 10*log10(Ps ./ (Ps*(1-gD).^2 + noiseAmp^2*mean(GT.^2)));
    for j = 1:length(driftTest)
        xD = A * sin(2*pi*driftTest(j)*t);
        trialSnr = zeros(1, numTrials);
        for k = 1:numTrials
            yT = filtfilt(bT, aT, xD + noiseAmp*noiseBank(k, :));
            trialSnr(k) = 10*log10(Ps / mean((yT - xD).^2));
        end
        driftTrial(i, j) = mean(trialSnr);
    end
end
fprintf('\n表 4  信号频率漂移时的平均 SNR / dB\n');
fprintf('%8s  %14s  %14s\n', 'f / Hz', '4th, 80 Hz', '6th, 60 Hz');
for j = 1:length(driftTest)
    fprintf('%8.0f  %14.2f  %14.2f\n', driftTest(j), driftTrial(1, j), driftTrial(2, j));
end


%% 6. 实验四：FIR 与 IIR 的延迟—降噪权衡

% 两类因果低通都设计成在 cutoffFreq 处衰减 3 dB，再比较“对齐后的 SNR”与“50 Hz 处的延迟”
% 窗函数法的设计频率是理想滤波器的截止点，该处实际衰减约 6 dB，因此先扫描设计频率
% 这里的“对齐”只用于评价波形，实时系统不能让输出提前到达
tapList = [9 17 25 29 33 49 65 97 129];
iirList = 1:8;
designGrid = 20:0.25:130;
firDelay = (tapList - 1)/2 / Fs * 1000;
firDesign = zeros(1, length(tapList));
firSnr = zeros(1, length(tapList));
firTrial = zeros(1, length(tapList));
iirDelay = zeros(1, length(iirList));
iirSnr = zeros(1, length(iirList));
iirTrial = zeros(1, length(iirList));
wCutBank = exp(-1i * wCut * (0:max(tapList)-1));

for i = 1:length(tapList)
    M = tapList(i);
    m = (0:M-1) - (M-1)/2;
    nz = m ~= 0;
    firWin = 0.54 - 0.46*cos(2*pi*(0:M-1)/(M-1));
    bestGap = inf;
    for j = 1:length(designGrid)
        wc = designGrid(j) / (Fs/2);
        ideal = wc * ones(1, M);
        ideal(nz) = sin(pi*wc*m(nz)) ./ (pi*m(nz));
        hTry = ideal .* firWin;
        hTry = hTry / sum(hTry);
        gapDb = abs(-20*log10(abs(sum(hTry .* wCutBank(1:M)))) - 10*log10(2));
        if gapDb < bestGap
            bestGap = gapDb;
            hFir = hTry;
            firDesign(i) = designGrid(j);
        end
    end
    if M == 33
        hFir33 = hFir;                % 供 validation_experiments 使用
    end
    gF = abs(sum(hFir .* exp(-1i*w0*(0:M-1))));
    firSnr(i) = 10*log10(Ps / (Ps*(1-gF)^2 + noiseAmp^2*sum(hFir.^2)));
    % 随机实验检验：按已知延迟对齐，去掉起始瞬态
    d = (M-1)/2;
    mseSum = 0;
    for k = 1:numTrials
        yT = filter(hFir, 1, cleanSignal + noiseAmp*noiseBank(k, :));
        mseSum = mseSum + mean((yT(M:N) - cleanSignal(M-d:N-d)).^2);
    end
    firTrial(i) = 10*log10(Ps / (mseSum/numTrials));
end

for i = 1:length(iirList)
    [bT, aT] = butter(iirList(i), cutoffFreq / (Fs/2));
    nT = 0:length(bT)-1;
    % 从 0 Hz 起展开相位，得到 50 Hz 处的真实滞后
    wP = linspace(0, w0, 200);
    HP = (bT * exp(-1i*nT'*wP)) ./ (aT * exp(-1i*nT'*wP));
    phP = unwrap(angle(HP));
    HT = (bT * exp(-1i*nT'*wGrid)) ./ (aT * exp(-1i*nT'*wGrid));
    iirDelay(i) = -phP(end) / (2*pi*f0) * 1000;
    iirSnr(i) = 10*log10(Ps / (Ps*(1-abs(HP(end)))^2 + noiseAmp^2*mean(abs(HT).^2)));
    shiftVec = exp(1i*2*pi*kSigned/N * (iirDelay(i)/1000*Fs));
    mseSum = 0;
    for k = 1:numTrials
        yT = filter(bT, aT, cleanSignal + noiseAmp*noiseBank(k, :));
        yT = real(ifft(fft(yT) .* shiftVec));
        mseSum = mseSum + mean((yT(innerIdx) - cleanSignal(innerIdx)).^2);
    end
    iirTrial(i) = 10*log10(Ps / (mseSum/numTrials));
end

fprintf('\n表 5  因果滤波器的延迟与对齐后 SNR（均在 %.0f Hz 处衰减 3 dB）\n', cutoffFreq);
fprintf('%12s  %10s  %10s  %10s\n', 'Filter', 'Delay/ms', 'Model/dB', 'Trials/dB');
for i = 1:length(tapList)
    fprintf('%8s%4d  %10.2f  %10.2f  %10.2f    设计频率 %.2f Hz\n', 'FIR', tapList(i), firDelay(i), firSnr(i), firTrial(i), firDesign(i));
end
for i = 1:length(iirList)
    fprintf('%8s%4d  %10.2f  %10.2f  %10.2f\n', 'IIR', iirList(i), iirDelay(i), iirSnr(i), iirTrial(i));
end

figTrade = figure('Name', 'Robustness and Trade-off', 'Color', 'w', 'Position', figPair);
tiledlayout(1, 2, 'TileSpacing', 'loose', 'Padding', 'compact');

nexttile;
plot(driftFreq, driftModel(1, :), 'Color', colorBlue, 'LineWidth', 1.8);
hold on;
plot(driftFreq, driftModel(2, :), 'Color', colorMuted, 'LineWidth', 1.8);
plot(driftTest, driftTrial(1, :), 'o', 'Color', colorBlue, 'MarkerFaceColor', [1 1 1], 'LineWidth', 1.3, 'MarkerSize', 6);
plot(driftTest, driftTrial(2, :), 'o', 'Color', colorMuted, 'MarkerFaceColor', [1 1 1], 'LineWidth', 1.3, 'MarkerSize', 6);
grid on;
xlabel('信号实际频率 / Hz');
ylabel('平均 SNR / dB');
title('(a) 信号频率漂移时的表现');
lg = legend({'4 阶，80 Hz', '6 阶，60 Hz'}, 'Location', 'southwest');
styleLegend(lg);
xlim([38 72]);
ylim([0 17]);
styleAxes(gca);

nexttile;
plot(firDelay, firSnr, '-o', 'Color', colorAqua, 'LineWidth', lineMain, 'MarkerFaceColor', colorAqua, 'MarkerSize', 6);
hold on;
plot(iirDelay, iirSnr, '-o', 'Color', colorOrange, 'LineWidth', lineMain, 'MarkerFaceColor', colorOrange, 'MarkerSize', 6);
orderPos = min(filterOrder, length(iirList));
plot(iirDelay(orderPos), iirSnr(orderPos), 'o', 'Color', colorInk, 'LineWidth', 1.5, 'MarkerSize', 12);
grid on;
xlabel('50 Hz 处的延迟 / ms');
ylabel('对齐后的 SNR / dB');
title('(b) 因果滤波的延迟与对齐后 SNR');
lg = legend({'FIR（9～129 抽头）', 'IIR（1～8 阶）', sprintf('本实验 %d 阶', filterOrder)}, 'Location', 'southeast');
styleLegend(lg);
xlim([0 68]);
ylim([8 15]);
styleAxes(gca);


%% 7. 保存图片与结果

exportgraphics(figBudget, 'figures/research/research_error_budget.png', 'Resolution', exportDPI);
exportgraphics(figModel, 'figures/research/research_model_prediction.png', 'Resolution', exportDPI);
exportgraphics(figTrade, 'figures/research/research_robustness_tradeoff.png', 'Resolution', exportDPI);

save('data/research_results.mat', ...
    'checkParseval', 'checkDifference', 'checkSuperposition', 'cutGain', ...
    'budgetTheory', 'causalDistMse', 'causalNoiseMse', 'causalTotalMse', ...
    'zeroDistMse', 'zeroNoiseMse', 'zeroTotalMse', ...
    'lagMs', 'snrLag', 'bestLagMs', 'bestLagSnr', 'predictedLagMs', 'snrNoisyInner', 'snrZeroInner', ...
    'orderList', 'cutoffFine', 'cutoffTest', 'snrModel', 'snrTrialMean', 'snrTrialStd', 'numTrials', ...
    'sigmaList', 'bestCutoffModel', 'bestCutoffTrial', ...
    'driftFreq', 'driftTest', 'driftModel', 'driftTrial', ...
    'tapList', 'firDelay', 'firDesign', 'firSnr', 'firTrial', 'hFir33', ...
    'iirList', 'iirDelay', 'iirSnr', 'iirTrial');

fprintf('\n图片已保存至：figures/research/\n');
fprintf('结果已保存至：data/research_results.mat\n');
fprintf('========================================\n');
fprintf('研究实验完成\n');
fprintf('========================================\n');
