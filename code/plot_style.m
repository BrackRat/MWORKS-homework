%% =========================================================
% plot_style.m
% MWORKS数字信号处理实验 - 全组统一绘图风格
% 各绘图脚本在绘图前调用：plot_style;
% ==========================================================

%% 1. 配色（每种信号在所有图中颜色固定）

colorInk    = [0.13 0.13 0.13];    % 原始纯净信号 / 参考曲线
colorGray   = [0.66 0.66 0.64];    % 含噪信号 / 背景曲线
colorBlue   = [0.165 0.471 0.839]; % 零相位滤波 filtfilt（主要结果）
colorOrange = [0.922 0.408 0.204]; % 因果滤波 filter / 对比结果
colorAqua   = [0.106 0.686 0.478]; % 加窗信号 / 第三组对比
colorAxis   = [0.20 0.20 0.20];    % 坐标轴与文字
colorMuted  = [0.45 0.45 0.43];    % 辅助线与标注

% 单色顺序色阶（浅 -> 深），用于热力图
colorRamp = [linspace(0.94, 0.10, 64)' linspace(0.96, 0.33, 64)' linspace(0.99, 0.68, 64)'];


%% 2. 字体与尺寸

fontName = 'Microsoft YaHei';
fontSize = 10;
legendFontSize = 9;
lineMain = 1.3;                    % 主要曲线线宽
lineThin = 0.8;                    % 背景曲线线宽
exportDPI = 300;                   % 导出分辨率

figWide  = [100 100 860 640];      % 三行子图
figTall  = [100 100 860 520];      % 两行子图
figPair  = [100 100 960 400];      % 一行两列子图
figSingle = [100 100 640 440];     % 单图


%% 3. 坐标轴与图例样式（用法：grid on; styleAxes(gca); styleLegend(lg);）

styleAxes = @(ax) set(ax, ...
    'FontName', fontName, ...
    'FontSize', fontSize, ...
    'LineWidth', 0.8, ...
    'XColor', colorAxis, ...
    'YColor', colorAxis, ...
    'GridLineStyle', '-', ...
    'GridAlpha', 0.15);

styleLegend = @(lg) set(lg, ...
    'FontSize', legendFontSize, ...
    'EdgeColor', [1 1 1], ...
    'Color', [1 1 1]);
