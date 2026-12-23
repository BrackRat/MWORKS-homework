%% =========================================================
% 09
% report_figures.m
% 功能：按总结报告的版心重画主流程结果，打印后文字仍然清晰
% 数据全部来自已有 .mat 文件，不做新的计算；配色见 plot_style.m
% ==========================================================

config;
load('data/signal_data.mat');
load('data/fft_results.mat', 'freqAxisSingle', 'cleanAmpSingle', 'noisyAmpSingle');
load('data/filter_results.mat', 'filteredSignal', 'filteredCausal', 'filteredAmpSingle', ...
    'responseFreq', 'responseMagDB', 'responsePhase', 'cutoffFreq');

if ~exist('figures/report', 'dir')
    mkdir('figures/report');
end

plot_style;
tMs = t * 1000;
snrOf = @(y) 10*log10(mean(cleanSignal.^2) / mean((y - cleanSignal).^2));
minusText = @(v) strrep(sprintf('%.2f', v), '-', '−');

%% 图 1：滤波前的信号，时域与频域

fig1 = figure('Name', 'Report Signal', 'Color', 'w', 'Position', [100 100 680 310]);
tiledlayout(1, 2, 'TileSpacing', 'loose', 'Padding', 'compact');
nexttile;
plot(tMs, noisySignal, 'Color', colorGray, 'LineWidth', 1.0);
hold on;
plot(tMs, cleanSignal, 'Color', colorInk, 'LineWidth', lineMain);
grid on;
xlabel('时间 / ms');
ylabel('幅值');
title('(a) 时域波形');
lg = legend({'含噪信号', '原始信号'}, 'Location', 'northeast', 'NumColumns', 2);
styleLegend(lg);
xlim([0 100]);
ylim([-2.2 3.0]);
styleAxes(gca);
nexttile;
plot(freqAxisSingle, noisyAmpSingle, 'Color', colorMuted, 'LineWidth', 1.0);
hold on;
xline(cutoffFreq, '--', 'Color', colorOrange);
text(cutoffFreq + 12, 0.55, sprintf('截止频率 %.0f Hz', cutoffFreq), 'FontName', fontName, 'FontSize', legendFontSize, 'Color', colorOrange);
text(cutoffFreq + 12, 1.0, sprintf('信号：%.0f Hz', f0), 'FontName', fontName, 'FontSize', legendFontSize, 'Color', colorInk);
text(230, 0.12, '噪声：分布在整个频带', 'FontName', fontName, 'FontSize', legendFontSize, 'Color', colorMuted);
grid on;
xlabel('频率 / Hz');
ylabel('单边幅值');
title('(b) 单边幅度谱');
xlim([0 Fs/2]);
ylim([0 1.15]);
styleAxes(gca);
exportgraphics(fig1, 'figures/report/report_signal.png', 'Resolution', exportDPI);

%% 图 2：滤波器的频率响应

fig2 = figure('Name', 'Report Response', 'Color', 'w', 'Position', [100 100 680 300]);
tiledlayout(1, 2, 'TileSpacing', 'loose', 'Padding', 'compact');
nexttile;
plot(responseFreq, responseMagDB, 'Color', colorOrange, 'LineWidth', 1.6);
hold on;
plot(responseFreq, 2*responseMagDB, 'Color', colorBlue, 'LineWidth', 1.6);
xline(cutoffFreq, '--', 'Color', colorMuted);
grid on;
xlabel('频率 / Hz');
ylabel('增益 / dB');
title('(a) 幅频响应');
lg = legend({'因果滤波', '零相位滤波'}, 'Location', 'southwest');
styleLegend(lg);
xlim([0 250]);
ylim([-80 5]);
styleAxes(gca);
nexttile;
phase0 = interp1(responseFreq, responsePhase, f0);
plot(responseFreq, responsePhase, 'Color', colorOrange, 'LineWidth', 1.6);
hold on;
plot(responseFreq, zeros(size(responseFreq)), 'Color', colorBlue, 'LineWidth', 1.6);
plot(f0, phase0, 'o', 'Color', colorOrange, 'MarkerFaceColor', colorOrange, 'MarkerSize', 7);
text(f0 + 12, phase0 + 8, sprintf('50 Hz：%s°', strrep(sprintf('%.1f', phase0), '-', '−')), ...
    'FontName', fontName, 'FontSize', legendFontSize, 'Color', colorOrange);
grid on;
xlabel('频率 / Hz');
ylabel('相位 / °');
title('(b) 相频响应');
xlim([0 250]);
ylim([-380 40]);
set(gca, 'YTick', [-360 -270 -180 -90 0]);
styleAxes(gca);
exportgraphics(fig2, 'figures/report/report_response.png', 'Resolution', exportDPI);

%% 图 3：同一个滤波器，两种结果

fig3 = figure('Name', 'Report Contradiction', 'Color', 'w', 'Position', [100 100 680 470]);
tiledlayout(2, 1, 'TileSpacing', 'loose', 'Padding', 'compact');
outs = [filteredCausal; filteredSignal];
cols = [colorOrange; colorBlue];
names = {'因果滤波', '零相位滤波'};
tags = {'(a) ', '(b) '};
for k = 1:2
    nexttile;
    plot(tMs, noisySignal, 'Color', [0.82 0.82 0.80], 'LineWidth', 0.8);
    hold on;
    plot(tMs, cleanSignal, '--', 'Color', colorInk, 'LineWidth', 1.0);
    plot(tMs, outs(k, :), 'Color', cols(k, :), 'LineWidth', 1.9);
    grid on;
    if k == 2
        xlabel('时间 / ms');
    end
    ylabel('幅值');
    title(sprintf('%s%s：SNR = %s dB', tags{k}, names{k}, minusText(snrOf(outs(k, :)))));
    lg = legend({'含噪信号', '原始信号', '滤波输出'}, 'Location', 'northeast', 'NumColumns', 3);
    styleLegend(lg);
    xlim([100 200]);
    ylim([-2.2 3.2]);
    styleAxes(gca);
end
exportgraphics(fig3, 'figures/report/report_contradiction.png', 'Resolution', exportDPI);

%% 图 4：滤波前后的幅度谱

fig4 = figure('Name', 'Report Filtered Spectrum', 'Color', 'w', 'Position', [100 100 680 280]);
plot(freqAxisSingle, 20*log10(max(noisyAmpSingle, 1e-6)), 'Color', colorGray, 'LineWidth', 0.9);
hold on;
plot(freqAxisSingle, 20*log10(max(filteredAmpSingle, 1e-6)), 'Color', colorBlue, 'LineWidth', 1.3);
xline(cutoffFreq, '--', 'Color', colorMuted);
text(cutoffFreq + 6, 8, sprintf('截止频率 %.0f Hz', cutoffFreq), 'FontName', fontName, 'FontSize', legendFontSize, 'Color', colorMuted);
grid on;
xlabel('频率 / Hz');
ylabel('幅值 / dB');
lg = legend({'滤波前', '零相位滤波后'}, 'Location', 'northeast', 'NumColumns', 2);
styleLegend(lg);
xlim([0 300]);
ylim([-80 20]);
styleAxes(gca);
exportgraphics(fig4, 'figures/report/report_filtered_spectrum.png', 'Resolution', exportDPI);

fprintf('报告用图已保存至：figures/report/\n');
