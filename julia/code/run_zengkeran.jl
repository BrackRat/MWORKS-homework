# 曾科然任务统一入口  在 MWORKS Syslab Julia 编辑器中运行本文件。
# 本入口从自身路径定位项目；不重新生成输入噪声，不修改持久工作目录。
using Dates
using Printf

let projectRoot=normpath(joinpath(@__DIR__,"..",".."))
    @assert !isempty(projectRoot) "Run this saved file in MWORKS Syslab"
    reportDir=joinpath(projectRoot,"report")
    if !isdir(reportDir); mkpath(reportDir); end
    statusFile=joinpath(reportDir,"run_status.txt")
    inputFile=joinpath(projectRoot,"data","signal_data.mat")
    startedAt=Dates.format(Dates.now(),dateformat"yyyy-mm-dd HH:MM:SS")
    open(statusFile,"w") do statusId
        println(statusId,"INCOMPLETE")
        @printf(statusId,"Started at runtime local time: %s\n",startedAt)
        @printf(statusId,"Input: %s\n",inputFile)
        println(statusId,"This run has not passed. Existing results may be from an earlier run.")
    end
    try
        Base.include(@__MODULE__,joinpath(@__DIR__,"filter_processing.jl"))
        Base.include(@__MODULE__,joinpath(@__DIR__,"result_evaluation.jl"))
        println("Zeng Keran digital filter task in MWORKS Syslab Julia")
        @printf("Project: %s\n",projectRoot)
        # include 在当前入口作用域内装载定义，显式调用最新方法以适配重复运行。
        filterResults=Base.invokelatest(filter_processing,projectRoot)
        evaluation=Base.invokelatest(result_evaluation,projectRoot)
        # 同一输入的旧 FIR 与当前 IIR 对照也必须成功后，整次运行才记为 PASS。
        Base.include(@__MODULE__,joinpath(@__DIR__,"compare_fir_iir.jl"))
        open(statusFile,"w") do statusId
            println(statusId,"PASS")
            @printf(statusId,"Started at runtime local time: %s\n",startedAt)
            @printf(statusId,"Completed at runtime local time: %s\n",Dates.format(Dates.now(),dateformat"yyyy-mm-dd HH:MM:SS"))
            @printf(statusId,"Input: %s\n",inputFile)
            println(statusId,"Filtering checks and evaluation completed successfully in MWORKS Syslab Julia.")
        end
        println("Completed: data/filter_results.mat, data/evaluation_results.mat")
        println("Figures: figures/filter/  Metrics and checks: report/")
    catch err
        open(statusFile,"w") do statusId
            println(statusId,"FAIL")
            @printf(statusId,"Started at runtime local time: %s\n",startedAt)
            @printf(statusId,"Failed at runtime local time: %s\n",Dates.format(Dates.now(),dateformat"yyyy-mm-dd HH:MM:SS"))
            @printf(statusId,"Input: %s\n",inputFile)
            @printf(statusId,"Error: %s\n",sprint(showerror,err))
            println(statusId,"Do not treat existing result files as a passed run.")
        end
        rethrow()
    end
end
