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
| 工程整合与图表规范 | 胡西塔尔·努尔兰 | `plot_style.m`、`report/figure_guide.md` | ✓ |
| 选题报告 | 周民宽 | `report/综合工程设计-1-选题报告.doc` | ✓ |
| 中期报告 | 曾科然 | [DOCX 图文版](report/综合工程设计-2-中期报告.docx) / [DOC 兼容版](report/综合工程设计-2-中期报告.doc) | ✓ |
| 总结报告 | 胡西塔尔·努尔兰 | `report/综合工程设计-3-总结报告.docx` | 待完成 |

---

## 2. 快速开始

在 MWORKS / Syslab 中把**当前工作目录设为项目根目录**（`pwd` 应显示 `...\MWORKS_DSP_Project`），然后按顺序运行：

```matlab
addpath('code');
signal_generation    % 已有 data/signal_data.mat 时可跳过
fft_analysis
filter_processing
result_evaluation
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
│   └─ plot_style.m          # 全组统一绘图风格
├─ data/                     # 各模块输出的 .mat 数据，见第 6 节
├─ figures/
│   ├─ signal/               # 1 张：时域波形
│   ├─ spectrum/             # 4 张：幅度谱、局部放大、相位谱、加窗
│   ├─ filter/               # 3 张：频率响应、时域对比、频谱对比
│   └─ evaluation/           # 3 张：指标柱状图、误差对比、参数对比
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

---

## 7. 协作规范

- **文件归属**：每个脚本由第 1 节中的负责人维护；`config.m` 和 `plot_style.m` 影响全组，修改前先在组内商量。
- **数据统一**：所有人使用同一份 `signal_data.mat`；滤波模块需要的频谱数据直接读取 `fft_results.mat`。
- **图表风格**：绘图前调用 `plot_style;`，按约定用色：原始信号深灰、含噪信号浅灰、零相位滤波蓝色、因果滤波橙色、加窗信号青绿色。图中文字使用中文，子图按 (a)(b)(c) 编号，用 `exportgraphics` 以 300 dpi 导出。
- **脚本命名**：M 脚本名只能以字母开头，只含英文字母、数字和下划线，例如 `signal_generation.m`；不要用中文、空格、短横线，也不要用数字开头。
