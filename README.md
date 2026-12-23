# MWORKS 数字信号处理课程设计

基于 **MWORKS / Syslab**（M 语言），完成含噪正弦信号的生成、FFT 频谱分析、数字滤波和结果评价，验证低通滤波对含噪正弦信号的降噪效果。

```text
生成含噪信号 → FFT 频谱分析 → Butterworth 低通滤波 → SNR / MSE 评价
```

---

## 1. 分工与进度

| 模块 | 负责人 | 文件 | 状态 |
|---|---|---|:---:|
| 含噪信号生成 | 胡西塔尔·努尔兰 | `config.m`、`signal_generation.m` | ✓ |
| FFT 频谱分析 | 周民宽 | `fft_analysis.m` | ✓ |
| 数字滤波 | 曾科然 | `filter_processing.m` | ✓ |
| 结果评价 | 曾科然 | `result_evaluation.m` | ✓ |
| 补充实验与研究实验 | 胡西塔尔·努尔兰 | `supplementary_experiments.m`、`research_experiments.m`、`validation_experiments.m`、`concept_figures.m`、`report_figures.m` | ✓ |
| 工程整合与图表规范 | 胡西塔尔·努尔兰 | `plot_style.m`、`report/figure_guide.md` | ✓ |
| 选题报告 | 周民宽 | `report/综合工程设计-1-选题报告.doc` | ✓ |
| 中期报告 | 曾科然 | [DOCX 图文版](report/综合工程设计-2-中期报告.docx) / [DOC 兼容版](report/综合工程设计-2-中期报告.doc) | ✓ |
| 总结报告 | 胡西塔尔·努尔兰 | `report/综合工程设计-3-总结报告-初稿.docx` | 初稿，待校对 |

---

## 2. 快速开始

在 MWORKS / Syslab 中把**当前工作目录设为项目根目录**（`pwd` 应显示 `...\MWORKS_DSP_Project`），然后按顺序运行：

```matlab
addpath('code');
% signal_generation  % 已有 data/signal_data.mat，不要重新运行
fft_analysis
filter_processing
result_evaluation
supplementary_experiments
research_experiments
validation_experiments
concept_figures
report_figures
```

> ⚠️ 全组共用同一份 `data/signal_data.mat`，**不要重新生成噪声**。如果只想重画图，从 `fft_analysis` 开始运行即可。

---

## 3. 实验参数

参数统一保存在 `code/config.m`，修改前需在组内商量。

| 参数 | 数值 | 说明 |
|---|---:|---|
| `Fs` | 1000 Hz | 采样频率 |
| `duration` | 1 s | 信号时长 |
| `f0` | 50 Hz | 正弦信号频率 |
| `A` | 1 | 正弦信号幅值 |
| `noiseAmp` | 0.4 | 高斯白噪声标准差 |
| `seed` | 2026 | 随机数种子，保证各成员数据一致 |
| `filterOrder` | 4 | Butterworth 滤波器阶数 |
| `cutoffFreq` | 80 Hz | 低通截止频率 |

原始信号 $x(t)=A\sin(2\pi f_0 t)$，含噪信号 $y(t)=x(t)+n(t)$，其中 $n(t)$ 为高斯白噪声。

---

## 4. 主要结果

![滤波前后时域对比](figures/filter/filter_time_comparison.png)

**表 1  滤波前后指标对比**（4 阶 Butterworth，截止 80 Hz）

| 信号 | SNR / dB | MSE |
|:---|---:|---:|
| 滤波前（含噪信号） | 5.02 | 0.1574 |
| 因果滤波 `filter` | −3.78 | 1.1927 |
| 零相位滤波 `filtfilt` | **13.57** | **0.0220** |

- 零相位滤波使 SNR 提升 8.55 dB，MSE 降至原来的约 1/7。
- 因果滤波同样能去除噪声，但在 50 Hz 处有约 5.5 ms 的相位延迟，输出与原信号错位，因此按逐点误差计算的 SNR 反而下降。

**表 2  不同参数下零相位滤波的 SNR / dB**（加粗为本实验参数）

| 阶数 | 60 Hz | 80 Hz | 100 Hz | 120 Hz |
|:---:|---:|---:|---:|---:|
| 2 | 9.27 | 13.10 | 12.93 | 12.14 |
| 4 | 12.58 | **13.57** | 12.48 | 11.70 |
| 6 | 14.45 | 13.29 | 12.32 | 11.56 |

截止频率过低会衰减 50 Hz 信号，过高则保留更多噪声。6 阶、60 Hz 在本组数据上最优，但这只针对单条噪声记录，主参数仍保持 4 阶、80 Hz。

**表 3  不同噪声强度下的零相位滤波效果**（每种强度 40 条噪声的平均值）

| 噪声标准差 | 滤波前 SNR / dB | 滤波后 SNR / dB | 提升 / dB |
|:---:|---:|---:|---:|
| 0.1 | 16.96 | 24.69 | 7.73 |
| 0.2 | 10.94 | 19.13 | 8.18 |
| 0.4 | 4.92 | 13.22 | 8.30 |
| 0.6 | 1.40 | 9.72 | 8.31 |
| 0.8 | −1.10 | 7.22 | 8.32 |
| 1.0 | −3.04 | 5.29 | 8.32 |

- 频谱泄漏：50.5 Hz（非整周期）信号在 ±5 Hz 以外的能量占比，矩形窗为 4.01%，加 Hamming 窗后降至 0.055%。
- 滤波后相位：50 Hz 处因果滤波相对原始信号偏移 −98.5°，零相位滤波仅 0.1°。

**研究实验：滤波后的误差从哪里来？**

把误差拆成“幅度失真 + 相位错位 + 残余噪声”三部分，得到可以直接计算的误差模型：

- 因果滤波约 98% 的误差来自相位错位。把输出提前 5.4 ms 后，SNR 由 −3.74 dB 升到 12.82 dB（中间 800 点）。
- 在 30 组参数、每组 100 条噪声的检验中，模型与实验均值最多相差 0.19 dB。
- 噪声越强，最佳截止频率越低；信号频率由 50 Hz 漂移到 55 Hz 时，4 阶 80 Hz 只损失 0.15 dB，6 阶 60 Hz 损失 3.47 dB。这主要取决于截止频率的余量，与阶数关系不大。
- 各滤波器在 80 Hz 处都衰减 3 dB 时，4 阶 IIR 的延迟为 5.5 ms，对齐后 12.8 dB；窗函数法 FIR 达到相近水平约需 14 ms。
- 换成低频噪声、高频噪声或加入 150 Hz 干扰，模型与实验最多相差 0.38 dB；记录越短，端点影响越大，100 点时相差 0.84 dB。

![误差来源与延迟补偿](figures/research/research_error_budget.png)

每张图的含义见 **[图表阅读指南](report/figure_guide.md)**。

---

## 5. 目录结构

```text
MWORKS_DSP_Project/
├─ code/
│   ├─ config.m              # 全组统一参数
│   ├─ signal_generation.m   # 01 生成含噪信号
│   ├─ fft_analysis.m        # 02 FFT 频谱分析（幅度谱、相位谱、Hamming 加窗）
│   ├─ filter_processing.m   # 03 Butterworth 设计，因果 / 零相位滤波
│   ├─ result_evaluation.m   # 04 SNR / MSE 评价与参数对比
│   ├─ supplementary_experiments.m  # 05 补充实验：噪声强度、频谱泄漏、滤波后相位
│   ├─ research_experiments.m  # 06 研究实验：误差分解、模型检验、稳健性、延迟权衡
│   ├─ validation_experiments.m  # 07 验证实验：输入检查、噪声类型、记录长度、功率谱
│   ├─ concept_figures.m     # 08 报告用概念图
│   ├─ report_figures.m      # 09 报告用合并图
│   └─ plot_style.m          # 全组统一绘图风格
├─ data/                     # 各模块输出的 .mat 数据，见第 6 节
├─ figures/
│   ├─ signal/               # 1 张：时域波形
│   ├─ spectrum/             # 4 张：幅度谱、局部放大、相位谱、加窗
│   ├─ filter/               # 3 张：频率响应、时域对比、频谱对比
│   ├─ evaluation/           # 3 张：指标柱状图、误差对比、参数对比
│   ├─ supplement/           # 3 张：噪声强度、频谱泄漏、滤波后相位谱
│   ├─ research/             # 6 张：研究路线、向量示意、误差来源、模型检验、适用范围、滤波器选择
│   └─ report/               # 4 张：总结报告使用的合并图
├─ report/                   # 选题 / 中期 / 总结报告与图表阅读指南
└─ README.md
```

---

## 6. 数据接口

每个模块读取上游的 `.mat` 文件，并输出自己的结果。在 MWORKS 中用 `load('data/xxx.mat')` 加载。

| 文件 | 由谁生成 | 主要变量 |
|---|---|---|
| `signal_data.mat` | `signal_generation` | `Fs`、`N`、`t`、`cleanSignal`、`noise`、`noisySignal`、`signalPower`、`snrBefore` |
| `fft_results.mat` | `fft_analysis` | `freqAxisSingle`、`cleanAmpSingle`、`noisyAmpSingle`、`windowedAmpSingle`、`cleanPhaseSingle`、`noisyPhaseSingle`、`hammingWin`、`cleanPeakFreq` |
| `filter_results.mat` | `filter_processing` | `b`、`a`、`filterPoles`、`filteredSignal`（零相位，主要结果）、`filteredCausal`、`filteredAmpSingle`、`responseFreq`、`responseMagDB`、`responsePhase` |
| `evaluation_results.mat` | `result_evaluation` | `snrBefore`、`snrAfter`、`snrCausal`、`mseBefore`、`mseAfter`、`mseCausal`、`snrTable`（行：阶数，列：截止频率） |
| `supplement_results.mat` | `supplementary_experiments` | `noiseList`、`noiseSnrIn`、`noiseSnrOut`、`noiseSnrStd`、`noiseSnrGain`、`leakRectRatio`、`leakHammingRatio`、`filteredPhaseSingle`、`shiftCausal`、`shiftZero` |
| `research_results.mat` | `research_experiments` | `budgetTheory`、`lagMs`、`snrLag`、`snrModel`、`snrTrialMean`、`bestCutoffModel`、`driftTrial`、`firDelay`、`firSnr`、`iirDelay`、`iirSnr`、`firDesign`、`hFir33`、`iirTrial` |
| `validation_results.mat` | `validation_experiments` | `colorModel`、`colorTrial`、`lengthList`、`lengthTrial`、`lengthModel`、`welchFreq`、`psdNoisy`、`psdOut`、`highDrop`、`pairDiff`、`altDrift` |

---

## 7. 协作规范

- **文件归属**：每个脚本由第 1 节中的负责人维护；`config.m` 和 `plot_style.m` 影响全组，修改前先在组内商量。
- **数据统一**：所有人使用同一份 `signal_data.mat`；滤波模块需要的频谱数据直接读取 `fft_results.mat`。
- **图表风格**：绘图前调用 `plot_style;`，按约定用色：原始信号深灰、含噪信号浅灰、零相位滤波蓝色、因果滤波橙色、加窗信号青绿色。图中文字使用中文，子图按 (a)(b)(c) 编号，用 `exportgraphics` 以 300 dpi 导出。
- **脚本命名**：M 脚本名只能以字母开头，只含英文字母、数字和下划线，例如 `signal_generation.m`；不要用中文、空格、短横线，也不要用数字开头。
