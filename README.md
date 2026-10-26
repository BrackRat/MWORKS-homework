# MWORKS 数字信号处理课程设计

基于 MWORKS.Syslab 完成含噪正弦信号、FFT 分析、低通滤波和指标评价。曾科然负责的滤波模块已使用 MWORKS 配套原生 Julia 实际运行通过，包含 4 阶 80 Hz Butterworth、参数比较及旧 FIR 方案对照。

## 环境

实测环境：MWORKS.Syslab 26.6.3.8446、配套 Julia 1.10.10、TyBase 1.0.13、TyMath、TyPlot、DSP 0.7.10。请使用已配置相应包的 MWORKS Julia 环境；单独安装普通 Julia 并不能获得 Ty 库。工程复用 Syslab 的共享环境，不附带本机 Julia 缓存或全局 Manifest。

MAT 读写使用 TyBase，FFT 与因果滤波使用 TyMath，绘图使用 TyPlot。本机 TySignalProcessing 扩展授权受限，滤波器设计、双向滤波及频响使用环境已有的 DSP。M 语言兼容文件保留在 `code/`；MImport 授权未通过，因此该兼容路径尚未实际验收。

## 直接运行

在 MWORKS 中以 Julia 模式打开并运行 `julia/code/run_zengkeran.jl`。入口按文件位置寻找工程，无需更改 Syslab 当前工作目录。

Windows PowerShell 也可在本工程根目录执行：

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\run_mworks.ps1
```

启动器从当前用户的 `.syslab/syslab-env.ini` 读取 MWORKS Julia 路径，不要求软件安装在特定盘符。配置不可用时可显式指定 MWORKS 启动器：

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\run_mworks.ps1 -JuliaLauncher "C:\实际安装位置\bin\julia-ty.bat"
```

加 `-CheckOnly` 只检查启动器、入口与输入文件路径，不运行 Julia。完整运行以 `report/run_status.txt` 首行 `PASS` 为成功依据，异常会抛出并留下失败状态。

## 输入与参数

全组共用并提交 `data/signal_data.mat`，滤波入口直接加载它，不重新生成噪声。采样率 1000 Hz、长度 1000、正弦频率 50 Hz、幅值 1、噪声标准差 0.4，原始生成种子 2026。输入 SHA256：

```text
bacb80248eb0b4e26225b80fc43ee971f88192376af591ce516bd8c16ebe1dd8
```

`code/config.m`、`signal_generation.m`、`fft_analysis.m` 是小组原有模块，`data/fft_results.mat` 是原有 FFT 输出。已有统一数据时无需重新运行信号生成。Julia 滤波参数见 `julia/code/config.jl`，变更 Fs/f0 时必须与共享 MAT 一致。

## 文件与输出

- `julia/code/filter_processing.jl`：Butterworth 设计、因果与双向处理、12 组参数比较。
- `julia/code/result_evaluation.jl`：SNR、MSE、噪声功率、纯净分量失真及汇总。
- `julia/code/compare_fir_iir.jl`：相同输入下的 64 抽头 FIR 与 IIR 比较。
- `julia/code/run_zengkeran.jl`：完整入口；上述步骤全部完成后才写 PASS。
- `tests/test_scripts.jl`：独立脚本检查入口。
- `docs/`：实现说明、测试设计及已知验证边界。

运行会生成 `data/filter_results.mat`、`evaluation_results.mat`、`fir_iir_comparison.mat`，`figures/filter/` 下 7 张图，以及 `report/` 下 6 行主指标、48 行参数记录、8 行 FIR/IIR 记录和运行状态。生成结果、日志和 Word 报告默认不纳入代码提交。中期报告保留在本地 `report/`，按课程要求单独提交。

## 结果与解释

4 阶 80 Hz Butterworth 离线双向方案：全长 SNR 从 5.020867 dB 提高到 13.570003 dB；两端各排除 0.05 s 后，从 5.066428 dB 提高到 13.535846 dB，改善 8.469418 dB。双向滤波为离线方法，稳态响应为 |H|²，等效阶数加倍。

原 Python 图使用未固定种子的重新抽样噪声、64 抽头 Hamming 窗 FIR、因果单向滤波和 Welch 功率谱密度。64 抽头实际为 63 阶，群延迟 31.5 ms。当前主方案使用共享 MAT、Butterworth 和 FFT 幅度谱，因此波形与频谱不应完全相同。FIR 的 80 Hz 点约为 −6 dB，Butterworth 单向约为 −3 dB，两个同名截止频率的含义也不同。对照已在 MWORKS 中用相同数据复现；不能凭外观或未补偿延迟的 SNR 给 FIR/IIR 排名。

## 验证

在同一 MWORKS Julia 环境运行 `tests/test_scripts.jl`。98 项检查已通过，覆盖独立差分方程、解析 Butterworth 响应、稳定性、奇偶长度 FFT、Parseval、CSV/MAT 往返和共享输入不变。完整入口另行实际运行通过，包括 FIR/IIR 对照。测试会在本地生成结果文件；M 语言兼容版本与跨库边界逐点比较尚未验收。

GitHub 操作见 `docs/GITHUB_PUSH_GUIDE.md`。不要把 Windows 安装路径、许可证或 Julia 缓存提交到仓库。