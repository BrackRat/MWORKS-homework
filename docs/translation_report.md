# 曾科然数字滤波模块 Julia 适配报告

日期 2026-10-26。本次将曾科然负责的数字滤波、参数比较和结果评价适配到 MWORKS Syslab 配套 Julia 环境。保留原 M语言代码，并使用小组已经生成的 `data/signal_data.mat`；没有重新生成随机噪声。

## 范围和文件对应

四个源文件分别对应一个同名 Julia 文件，未合并或拆分业务模块：

- `code/config.m` → `julia/code/config.jl`
- `code/filter_processing.m` → `julia/code/filter_processing.jl`
- `code/result_evaluation.m` → `julia/code/result_evaluation.jl`
- `code/run_zengkeran.m` → `julia/code/run_zengkeran.jl`

`filter_processing`、`result_evaluation` 及 `zeng_response`、`zeng_metrics`、`zeng_hf_power`、`zeng_spectrum`、`zeng_write_csv` 保持同名。原有任务说明、参数含义、指标定义及离线双向处理说明均转为 Julia 注释保留；新增注释解释配置作用域、MAT 标量、频响网格和图形接口适配。

上游 `signal_generation.m`、`fft_analysis.m` 不在此次转换范围内。其代码和既有 MAT 输出保留，Julia 滤波模块只共用现有输入文件。

## 环境和函数映射

目标环境为 MWORKS.Syslab 26.6.3.8446 配套 Julia 1.10.10；实际测试日志报告版本为 `1.10.10+12`。优先复用已可用的 Ty 库：FFT 为 `TyMath.ty_fft`，因果滤波为 `first(TyMath.filter1(...))`，极点为 `TyMath.roots`，相位展开为 `TyMath.unwrap`。MAT 读写为 `TyBase.load(...; toworkspace=false)` 和 `TyBase.save(...,"-mat"; ...)`；全部曲线及 PNG 由 TyPlot 生成。

当前 MImport 和 TySignalProcessing 模块没有有效授权。因此，仅 Butterworth 设计、离线双向滤波和频率响应改用当前环境已安装的 DSP 0.7.10：`digitalfilter` 配合 `Lowpass` 与 `Butterworth`、`PolynomialRatio`、`filtfilt`、`freqresp`。没有修改许可机制，没有安装新包。此处替换保留低通设计和双向响应的数学目标，但不能据此声称两种库的边界处理逐点相同。

## 保持的行为和接口适配

主参数仍为 4 阶原型、80 Hz 截止频率。仍比较阶数 2、4、6 与截止频率 60、80、100、120 Hz 的 12 组组合；每组分别进行因果与离线处理、全长与两端各裁 0.05 秒评价，产生 48 行参数记录。SNR 和 MSE 包含未补偿的幅值及相位失真，未通过时移或增益补偿改善评价值。

MAT 输出、两份 CSV、五张图、检查日志以及入口 `INCOMPLETE/PASS/FAIL` 状态逻辑保留。所有路径由 `@__DIR__` 和项目根目录确定，不改变持久工作目录。

Julia 使用一维向量、显式广播及整数索引；`scalar(x)` 兼容 MAT 数值标量与单元素数组。配置文件最终返回 NamedTuple，并在独立 Module 中加载，避免依赖函数内 `include` 隐式创建局部变量。TyPlot 的 `figsize/dpi` 替代 M 图窗 `Position`，叠加曲线前显式调用 `hold("on")`。入口通过 `Base.invokelatest` 调用新装载方法，适配重复运行。

## 验证结果和边界

实际通过 `tests/test_scripts.jl` 的 98 项脚本级断言，记录见 `tests/script_test_results.txt`。测试采用原始 MAT、独立差分方程、解析 Butterworth 响应、奇偶频谱校准、Parseval 功率、稳定性及导出往返检查。日志确认输入全长 SNR 为 5.0209 dB，主方案离线全长 SNR 为 13.5700 dB、裁边后为 13.5358 dB。

M语言兼容版本尚未运行，因此 M 与 Julia 逐点结果比较为 **N/A**。98 项脚本级测试不能替代正式入口运行。

正式端到端验证状态：**已通过，见 report/run_status.txt**。最终入口结果及完整运行证据统一见 `docs/test_report.md` 和 `report/run_status.txt`。
