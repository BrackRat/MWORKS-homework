# 验证设计

测试使用 MWORKS.Syslab 26.6.3.8446 原生 Julia 1.10.10 会话，不改变持久工作目录。
原始输入为 data/signal_data.mat，固定 SHA-256 bacb80248eb0b4e26225b80fc43ee971f88192376af591ce516bd8c16ebe1dd8。

## 脚本级测试

入口 tests/test_scripts.jl。在独立测试模块中读取四个同名 Julia 文件。
config 检查采样、信号与主设计参数；filter_processing 使用现有信号进行完整计算；result_evaluation 检查 MAT、CSV 和五张图；run_zengkeran 仅在本阶段作解析检查，正式执行留给端到端测试。

核心数值对照采用独立直接差分方程与数字 Butterworth 解析幅频关系，不复用被测设计函数形成期望值。
检查 50、80、100 Hz 响应、极点、因果信号、独立 MSE/SNR、噪声功率降低、奇偶长度频谱、DC/Nyquist、Parseval 及 150 Hz 校准信号。
另外检查 MAT 往返精确一致、CSV 6/48 行20列、文件存在和非空、工作目录及输入SHA不变。
数值对照容差按独立物理量设置，详细阈值在测试源码中明确。

## 整体测试

脚本级测试通过后，独立执行 julia/code/run_zengkeran.jl，检查 report/run_status.txt 为本次 PASS，核对生成文件和共享输入未改变。
检查五张图的标签、图例、频谱主峰、相位及边界现象；报告只引用对应 CSV 数值。

## 限制

当前 MImport 与 TySignalProcessing 扩展没有有效模块授权，未进行 M 兼容版逐点比较。原生 Julia 以数学对照及统一输入验证，不宣称 M 版已运行通过。
性能对比与跨随机样本统计不属于本次课程任务验收，不作速度或普遍最优声明。
