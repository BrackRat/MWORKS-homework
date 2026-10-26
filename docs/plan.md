# 曾科然数字滤波模块 Syslab Julia 适配计划

日期 2026-10-26。先完成工程解析，再进行同名文件转换、逐脚本测试、整体测试和报告。
已先阅读 Syslab 高频转换差异、工作流合同、转换规则及计划模板。

## 工程解析

原工程共六个 M 文件。上游 signal_generation.m、fft_analysis.m 及其既有 MAT 输出保留；本次不重建随机数据，也不改动两位组员的上游模块。
本次转换范围为 config.m、filter_processing.m、result_evaluation.m、run_zengkeran.m 四个文件。
入口依赖为 run_zengkeran -> filter_processing -> config + signal_data.mat；然后 result_evaluation -> filter_results.mat。
源代码及注释已完整读取。参数、两类滤波、48行参数记录、MAT/CSV/五张图输出和状态逻辑均保持。

## 运行环境与映射

MWORKS.Syslab 26.6.3.8446，配套 Julia 1.10.10，环境位于 C:/Users/Public/TongYuan/.julia/environments/v1.10。
原生 MImport 和 TySignalProcessing 当前仍无有效模块授权；不修改授权机制。
TyMath 的 ty_fft、filter1、roots，TyBase 的 MAT load/save，以及 TyPlot 绘图已完成实际 API 探针。
仅在不可用的滤波设计和双向处理处使用当前环境已安装的开源 DSP 0.7.10；不安装新包。
butter -> DSP.digitalfilter/Butterworth/Lowpass；filter -> TyMath.filter1；filtfilt -> DSP.filtfilt；freqz -> DSP.freqresp；fft -> TyMath.ty_fft；roots -> TyMath.roots；load/save -> TyBase.load/save("-mat")；绘图 -> TyPlot。

## 一对一文件与任务

- convert:config：code/config.m -> julia/code/config.jl。状态 done。保留统一变量并返回配置值。
- convert:filter_processing：code/filter_processing.m -> julia/code/filter_processing.jl。状态 done。保持函数和辅助函数名称、顺序与主要控制流。
- convert:result_evaluation：code/result_evaluation.m -> julia/code/result_evaluation.jl。状态 done。保持统一指标矩阵、CSV和图。
- convert:run_zengkeran：code/run_zengkeran.m -> julia/code/run_zengkeran.jl。状态 done。保持INCOMPLETE/PASS/FAIL，Julia入口通过@__DIR__定位。
- test-script:config：tests/test_scripts.jl 配置与原有标准核对。依赖 convert:config。状态 done。
- test-script:filter_processing：tests/test_scripts.jl 调用滤波模块，频谱校准、稳定性、有限长度与物理响应检查。依赖 convert:filter_processing。状态 done。
- test-script:result_evaluation：tests/test_scripts.jl 调用评价模块，检查48行指标与导出。依赖 convert:result_evaluation。状态 done。
- test-script:run_zengkeran：tests/test_scripts.jl 解析入口和依赖；执行由单独端到端测试完成。依赖 convert:run_zengkeran。状态 done。
- test-overall:run_zengkeran：使用实际交付 run_mworks.ps1 调用 MWORKS 配套 julia-ty.bat 执行正式入口，核对PASS与文件。依赖全部脚本级测试。状态 done。
- report:test_design：docs/test_design.md。状态 done。
- report:test_report：docs/test_report.md。状态 done。
- report:translation_report：docs/translation_report.md。状态 done。
- report:issues：docs/issues.md。状态 done。
- report:compliance_report：docs/compliance_report.md。状态 done。

## 测试范围

使用同一原始MAT、对照解析Butterworth响应、验证因果filter1与独立差分方程、验证谱归一化与Parseval、检查数据往返及完整入口。
M语言兼容版因MImport授权不可运行，不能声称与该版本逐点比较已通过；Julia验证使用独立数学约束及输入数据一致性。
不改变持久Syslab工作目录。报告仅使用实际生成的数值和TyPlot图像。
