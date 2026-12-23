%% =========================================================
% 08
% concept_figures.m
% 功能：绘制总结报告用的概念图
% 1. 研究路线图
% 2. 用旋转向量说明相位差与误差的关系
% ==========================================================

config;
load('data/signal_data.mat');
load('data/filter_results.mat', 'b', 'a', 'filteredCausal');
load('data/research_results.mat', 'numTrials', 'snrTrialMean');

noiseCut = 100 * (1 - mean(filter(b, a, noise).^2) / mean(noise.^2));
snrDrop = 10*log10(mean((filteredCausal - cleanSignal).^2) / mean(noise.^2));

if ~exist('figures/research', 'dir')
    mkdir('figures/research');
end

plot_style;
figPair = [100 100 680 320];          % 按报告版心设置，打印后文字约 8 磅
fontSize = 9;


%% 1. 研究路线图

figRoute = figure('Name', 'Research Route', 'Color', 'w', 'Position', [100 100 700 270]);
axes('Position', [0.01 0.02 0.98 0.96]);
hold on;

boxX = [0.2 2.65 5.1 7.55 10.0];
boxW = 2.0;
boxHead = {'现象', '问题', '模型', '检验', '结论'};
boxLine1 = {sprintf('噪声减少 %.0f%%', noiseCut), '误差由哪些', '幅度 + 相位', sprintf('%d 条噪声', numTrials), '分清误差来源'};
boxLine2 = {sprintf('SNR 降低 %.1f dB', snrDrop), '部分组成', '+ 残余噪声', sprintf('%d 组参数', numel(snrTrialMean)), '再选择参数'};
boxColor = [colorOrange; colorMuted; colorBlue; colorAqua; colorInk];

for k = 1:5
    x0 = boxX(k);
    fill([x0 x0+boxW x0+boxW x0], [2.55 2.55 4.75 4.75], [0.965 0.965 0.96], 'EdgeColor', 'none');
    fill([x0 x0+boxW x0+boxW x0], [4.1 4.1 4.75 4.75], boxColor(k, :), 'EdgeColor', 'none');
    text(x0 + boxW/2, 4.42, boxHead{k}, 'HorizontalAlignment', 'center', ...
        'FontName', fontName, 'FontSize', 12, 'Color', [1 1 1]);
    text(x0 + boxW/2, 3.6, boxLine1{k}, 'HorizontalAlignment', 'center', ...
        'FontName', fontName, 'FontSize', fontSize, 'Color', colorAxis);
    text(x0 + boxW/2, 3.05, boxLine2{k}, 'HorizontalAlignment', 'center', ...
        'FontName', fontName, 'FontSize', fontSize, 'Color', colorAxis);
    if k < 5
        plot([x0+boxW+0.06 x0+boxW+0.28], [3.65 3.65], 'Color', colorMuted, 'LineWidth', 1.5);
        fill(x0+boxW+[0.26 0.41 0.26], [3.5 3.65 3.8], colorMuted, 'EdgeColor', 'none');
    end
end

% 下方：支撑研究的软件流程
flowText = {'信号生成', 'FFT 频谱分析', '数字滤波', '结果评价', '补充与研究实验'};
plot([0.2 12.0], [2.05 2.05], '-', 'Color', [0.85 0.85 0.84], 'LineWidth', 1);
for k = 1:5
    x0 = boxX(k);
    plot([x0 x0+boxW x0+boxW x0 x0], [0.75 0.75 1.45 1.45 0.75], 'Color', colorMuted, 'LineWidth', 1);
    text(x0 + boxW/2, 1.1, flowText{k}, 'HorizontalAlignment', 'center', ...
        'FontName', fontName, 'FontSize', fontSize, 'Color', colorAxis);
    if k < 5
        plot([x0+boxW+0.06 x0+boxW+0.28], [1.1 1.1], 'Color', colorMuted, 'LineWidth', 1);
        fill(x0+boxW+[0.26 0.39 0.26], [0.98 1.1 1.22], colorMuted, 'EdgeColor', 'none');
    end
end
text(0.2, 5.15, '研究路线', 'FontName', fontName, 'FontSize', 12, 'Color', colorInk);
text(0.2, 1.72, 'MWORKS 软件流程：各模块通过 .mat 文件交接数据', ...
    'FontName', fontName, 'FontSize', fontSize, 'Color', colorMuted);
xlim([0 12.2]);
ylim([0.4 5.5]);
axis off;


%% 2. 旋转向量示意图

w0 = 2*pi * f0 / Fs;
H0 = sum(b .* exp(-1i*w0*(0:length(b)-1))) / sum(a .* exp(-1i*w0*(0:length(a)-1)));
g = abs(H0);
wPath = linspace(0, w0, 200);
phasePath = unwrap(angle((b * exp(-1i*(0:length(b)-1)'*wPath)) ./ (a * exp(-1i*(0:length(a)-1)'*wPath))));
phi = phasePath(end);
delayMs = -phi / (2*pi*f0) * 1000;

figPhasor = figure('Name', 'Phasor Explanation', 'Color', 'w', 'Position', figPair);
tiledlayout(1, 2, 'TileSpacing', 'loose', 'Padding', 'compact');

nexttile;
theta = linspace(0, 2*pi, 200);
plot(cos(theta), sin(theta), '-', 'Color', [0.85 0.85 0.84], 'LineWidth', 1);
hold on;
hx = g*cos(phi);
hy = g*sin(phi);
plot([0 1], [0 0], 'Color', colorInk, 'LineWidth', 2.2);
plot([0 hx], [0 hy], 'Color', colorOrange, 'LineWidth', 2.2);
plot([1 hx], [0 hy], '--', 'Color', colorMuted, 'LineWidth', 2.2);
plot(1, 0, 'o', 'Color', colorInk, 'MarkerFaceColor', colorInk, 'MarkerSize', 7);
plot(hx, hy, 'o', 'Color', colorOrange, 'MarkerFaceColor', colorOrange, 'MarkerSize', 7);
arcT = linspace(0, phi, 60);
plot(0.25*cos(arcT), 0.25*sin(arcT), 'Color', colorMuted, 'LineWidth', 1.2);
text(0.2, -0.28, sprintf('%.1f°', abs(phi)*180/pi), 'FontName', fontName, 'FontSize', fontSize, 'Color', colorMuted);
text(0.3, 0.13, '原始信号', 'FontName', fontName, 'FontSize', fontSize, 'Color', colorInk);
text(-0.95, -0.42, '因果输出', 'FontName', fontName, 'FontSize', fontSize, 'Color', colorOrange);
text(0.52, -0.72, sprintf('误差 %.2f', abs(1-H0)), 'FontName', fontName, 'FontSize', fontSize, 'Color', colorMuted);
grid on;
title('(a) 50 Hz 分量的向量表示');
xlabel('同相分量');
ylabel('正交分量');
axis equal;
xlim([-1.5 1.7]);
ylim([-1.3 1.3]);
styleAxes(gca);

nexttile;
tt = 0:0.0001:0.06;
xRef = A * sin(2*pi*f0*tt);
yOut = A * g * sin(2*pi*f0*tt + phi);
fill([tt*1000 fliplr(tt*1000)], [xRef fliplr(yOut)], [0.99 0.90 0.86], 'EdgeColor', 'none');
hold on;
h1 = plot(tt*1000, xRef, 'Color', colorInk, 'LineWidth', 1.8);
h2 = plot(tt*1000, yOut, 'Color', colorOrange, 'LineWidth', 1.8);
tPeak = 1000/(4*f0);
plot([tPeak tPeak+delayMs], [1.12 1.12], 'Color', colorMuted, 'LineWidth', 1.8);
plot([tPeak tPeak], [1.04 1.20], 'Color', colorMuted, 'LineWidth', 1.2);
plot([tPeak+delayMs tPeak+delayMs], [1.04 1.20], 'Color', colorMuted, 'LineWidth', 1.2);
text(tPeak + delayMs + 1.5, 1.24, sprintf('滞后 %.1f ms', delayMs), 'HorizontalAlignment', 'left', ...
    'FontName', fontName, 'FontSize', fontSize, 'Color', colorMuted);
grid on;
xlabel('时间 / ms');
ylabel('幅值');
title('(b) 对应的时域波形');
lg = legend([h1 h2], {'原始信号', '因果输出'}, 'Location', 'northeast', 'NumColumns', 2);
styleLegend(lg);
xlim([0 60]);
ylim([-1.3 2.1]);
styleAxes(gca);


%% 3. 保存图片

exportgraphics(figRoute, 'figures/research/concept_research_route.png', 'Resolution', exportDPI);
exportgraphics(figPhasor, 'figures/research/concept_phasor.png', 'Resolution', exportDPI);
fprintf('概念图已保存至：figures/research/\n');
