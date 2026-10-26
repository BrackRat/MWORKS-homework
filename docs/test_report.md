# MWORKS 实际测试结论

使用 MWORKS.Syslab 26.6.3.8446 配套 julia-ty.bat，Julia日志版本1.10.10+12。
输入SHA256 bacb80248eb0b4e26225b80fc43ee971f88192376af591ce516bd8c16ebe1dd8。

## 脚本级测试

tests/test_scripts.jl 实际运行98/98通过，日志 tests/script_test_results.txt。
覆盖4个转换文件的解析、统一参数、独立差分方程、Butterworth解析响应、稳定性、独立MSE/SNR、奇偶频谱/DC/Nyquist/Parseval、CSV行列、MAT往返、图文件、输入与目录不变。
其后仅改善TyPlot的tightlayout并扩展正式入口加入FIR对照，核心数值保持一致；最终入口重新通过，不冒称再次执行98项测试。

## FIR补充校验

tests/fir_iir_comparison_checks.txt 实际通过。64抽头63阶FIR系数与独立窗sinc公式最大误差5.55e-17，对称误差0，DC增益1；相位导数群延迟31.4999999999点，理论31.5点。
FIR与IIR使用同一MAT，8行指标、2张对照图、独立MAT及摘要已生成。

## 正式入口

通过 run_mworks.ps1 独立执行 julia/code/run_zengkeran.jl，完成主滤波、参数评价和FIR对照后才写PASS。
日志 verification/mworks_julia_latest.log；最终 report/run_status.txt 记录运行时间和实际输入路径。
结果完整：3份结果MAT、7张PNG、6/48/8行CSV。
全长SNR 5.020867→13.570003 dB；内部5.066428→13.535846 dB。

## 验证边界

原M语言兼容版的MImport模块仍未通过授权，M与Julia逐点比较为N/A。已验证的是MWORKS原生Julia路径。
FIR/IIR未补偿SNR含相位延迟，不能用于单独排序；单条噪声的参数最优值不作普遍性结论。
正式中期报告已按用户模板填写并逐页渲染核对，共三页。
