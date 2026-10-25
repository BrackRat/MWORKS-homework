# MWORKS 数字信号处理课程设计

## 1. 项目简介

本项目基于 **MWORKS / Syslab** 平台，完成含噪正弦信号的生成、傅里叶变换频谱分析以及数字滤波处理。

整体流程如下：

```text
原始正弦信号
    ↓
加入高斯白噪声
    ↓
含噪正弦信号
    ↓
FFT 频谱分析
    ↓
数字滤波处理
    ↓
滤波前后对比
    ↓
结果评价与总结
```

项目目标是通过时域与频域分析验证数字滤波对含噪正弦信号的降噪效果。

---

## 2. 小组分工

PRIVATE

---

## 3. 项目目录

```text
MWORKS_DSP_Project/
│
├─ code/
│   ├─ config.m
│   ├─ signal_generation.m
│   ├─ fft_analysis.m
│
├─ data/
│   ├─ signal_data.mat
│   └─ fft_results.mat
│
├─ figures/
│   ├─ signal/
│   └─ spectrum/
│
├─ report/
│
└─ README.md
```

当前已完成：

- `config.m`
- `signal_generation.m`
- `fft_analysis.m`
- `signal_data.mat` 的生成
- `fft_results.mat` 的生成
- 原始正弦信号、白噪声、含噪信号的时域图
- 幅频特性曲线、相频特性曲线、加窗效果对比图

---

## 4. 实验参数

当前用以下参数：

| 参数 | 数值 | 说明 |
|---|---:|---|
| `Fs` | 1000 Hz | 采样频率 |
| `duration` | 1 s | 信号持续时间 |
| `f0` | 50 Hz | 原始正弦信号频率 |
| `A` | 1 | 正弦信号幅值 |
| `noiseAmp` | 0.4 | 高斯白噪声强度 |
| `seed` | 2026 | 随机数种子 |

原始信号：

\[
x(t)=A\sin(2\pi f_0t)
\]

含噪信号：

\[
y(t)=x(t)+n(t)
\]

其中 `n(t)` 为高斯白噪声。

固定随机数种子的目的是保证三位成员在不同电脑上使用相同实验数据时能够得到一致、可复现的结果。

---

## 5. MWORKS 使用要求

### 5.1 当前工作目录

运行项目前，请将 MWORKS / Syslab 当前工作目录设置为项目根目录：

```text
MWORKS_DSP_Project
```

例如：

```text
E:\MWorks\MWORKS_DSP_Project
```

可以使用：

```matlab
pwd
```

检查当前目录。

目录正确时：

```matlab
ls
```

应能看到：

```text
code
data
figures
report
README.md
```

---

## 6. 已完成模块

### 6.1 `config.m`

作用：

- 保存全组统一的实验参数；
- 避免不同成员自行修改采样频率、信号频率等参数；
- 保证 FFT 和滤波实验使用完全一致的设置。

主要变量：

```matlab
Fs
duration
f0
A
noiseAmp
seed
```

---

### 6.2 `signal_generation.m`

作用：

1. 生成 50 Hz 原始正弦信号；
2. 生成高斯白噪声；
3. 构造含噪正弦信号；
4. 计算滤波前信噪比；
5. 绘制时域波形；
6. 保存统一实验数据。

运行：

```matlab
signal_generation
```

成功后会生成：

```text
data/signal_data.mat
```

以及：

```text
figures/signal/signal_time_domain.png
```

当前实验中滤波前 SNR 约为：

```text
5.02 dB
```

---

### 6.3 `fft_analysis.m`

作用：

1. 加载 `signal_data.mat`；
2. 对纯净信号与含噪信号执行 FFT；
3. 计算双边/单边幅度谱与相位谱；
4. 引入 Hamming 窗对比频谱泄露抑制效果；
5. 绘制幅频特性曲线、相频特性曲线、加窗效果对比图；
6. 分析信号与噪声的频域分布特征；
7. 保存 FFT 结果，供滤波模块使用。

运行：

```matlab
fft_analysis
```

成功后会生成：

```text
data/fft_results.mat
figures/spectrum/spectrum_amplitude.png
figures/spectrum/spectrum_amplitude_zoom.png
figures/spectrum/spectrum_phase.png
figures/spectrum/spectrum_windowing.png
```

FFT 分析将验证 50 Hz 主频，并给出噪声频域分布分析，为滤波器截止频率（80 Hz）的选取提供依据。

---

## 7. 数据接口说明

### 7.1 `signal_data.mat`（含噪信号生成模块输出）

后续 FFT 和滤波模块必须优先使用：

```text
data/signal_data.mat
```

加载方式：

```matlab
load('data/signal_data.mat')
```

主要变量如下：

| 变量名 | 含义 |
|---|---|
| `Fs` | 采样频率 |
| `Ts` | 采样周期 |
| `N` | 采样点数 |
| `t` | 时间序列 |
| `cleanSignal` | 原始纯净正弦信号 |
| `noise` | 高斯白噪声 |
| `noisySignal` | 含噪正弦信号 |
| `signalPower` | 原始信号功率 |
| `noisePower` | 噪声功率 |
| `snrBefore` | 滤波前信噪比 |

### 7.2 `fft_results.mat`（FFT 频谱分析模块输出）

滤波模块可以使用 FFT 分析结果：

```text
data/fft_results.mat
```

加载方式：

```matlab
load('data/fft_results.mat')
```

主要变量如下：

| 变量名 | 含义 |
|---|---|
| `freqAxisSingle` | 单边频率轴 (0 ~ Fs/2) |
| `cleanAmpSingle` | 纯净信号单边幅度谱 |
| `noisyAmpSingle` | 含噪信号单边幅度谱 |
| `windowedAmpSingle` | 加窗含噪信号单边幅度谱 |
| `cleanPhaseSingle` | 纯净信号单边相位谱 |
| `noisyPhaseSingle` | 含噪信号单边相位谱 |
| `hammingWin` | Hamming 窗序列 |
| `noisyWindowed` | 加窗后的含噪信号 |
| `cleanPeakFreq` | 纯净信号主频峰值位置 |
| `noisyPeakFreq` | 含噪信号主频峰值位置 |

### 协作要求

所有成员 **不要重新生成噪声**，应直接加载 `signal_data.mat`。滤波模块如需频谱数据，请直接加载 `fft_results.mat`。

---

## 8. 后续模块计划

### 8.1 ~~FFT 频谱分析~~ ✓ 已完成

负责人：周民宽

文件：

```text
code/fft_analysis.m
```

状态：已完成，输出至 `data/fft_results.mat` 和 `figures/spectrum/`。

---

### 8.2 数字滤波

负责人：B

文件：

```text
code/filter_processing.m
```

初步方案：

- Butterworth 低通滤波器；
- 滤波器阶数：4；
- 截止频率：80 Hz。

主要任务：

- 加载 `signal_data.mat`；
- 设计数字滤波器；
- 对 `noisySignal` 进行滤波；
- 对比滤波前后的时域波形；
- 对比滤波前后的频谱；
- 保存滤波结果。

---

### 8.3 最终结果评价

文件：

```text
code/result_evaluation.m
```

计划使用：

- SNR（信噪比）
- MSE（均方误差）
- 时域波形对比
- 频域波形对比

验证滤波处理后的信号是否更加接近原始正弦信号。

---

## 9. 推荐运行顺序

完整项目最终运行顺序：

```text
config.m
    ↓
signal_generation.m
    ↓
fft_analysis.m
    ↓
filter_processing.m
    ↓
result_evaluation.m
```

当前阶段只需要保证：

```matlab
signal_generation
```

能够正常运行并生成统一实验数据。

---

## 10. 文件命名规范

MWORKS 的 M 脚本名称必须：

- 以字母开头；
- 只能包含字母、数字或下划线；
- 建议使用英文；
- 不使用空格、中文、短横线。

推荐：

```text
config.m
signal_generation.m
fft_analysis.m
filter_processing.m
result_evaluation.m
```

不推荐：

```text
00_config.m
01_signal.m
信号生成.m
signal-generation.m
signal generation.m
```

---

## 11. 小组协作规范

为了避免文件冲突：

- `config.m`：全组统一，非必要不要修改；
- `signal_generation.m`：由“含噪信号生成”负责人维护；
- `fft_analysis.m`：由 A 维护；
- `filter_processing.m`：由 B 维护；
- `result_evaluation.m`：最终汇总阶段维护；
- 所有人均使用同一个 `signal_data.mat`。

如果需要修改核心实验参数，应先在小组内统一后再修改 `config.m`。

---

## 12. 当前项目状态

```text
[√] 软件环境建立
[√] 项目目录建立
[√] config.m
[√] signal_generation.m
[√] fft_analysis.m
[√] 原始正弦信号生成
[√] 高斯白噪声生成
[√] 含噪正弦信号生成
[√] 固定随机数种子
[√] 信号数据保存
[√] 时域图生成
[√] FFT 频谱分析
[√] 幅频特性曲线
[√] 相频特性曲线
[√] Hamming 窗频谱泄露对比
[√] 频域噪声分布分析
[√] fft_results.mat 输出

[ ] 数字滤波
[ ] 滤波前后频谱对比
[ ] SNR / MSE 结果评价
[ ] 最终总结报告
```
