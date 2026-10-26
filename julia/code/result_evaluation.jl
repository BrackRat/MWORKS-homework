import TyBase
import TyPlot
using Printf

if !isdefined(@__MODULE__, :scalar)
    scalar(x) = x isa Number ? x : only(x)
end

function result_evaluation(projectRoot = normpath(joinpath(@__DIR__, "..", "..")))
    # 曾科然 统一评价与参数实验汇总  MWORKS Syslab Julia 同名适配
    F=TyBase.load(joinpath(projectRoot,"data","filter_results.mat"); toworkspace=false)
    reportDir=joinpath(projectRoot,"report")
    figureDir=joinpath(projectRoot,"figures","filter")
    if !isdir(reportDir); mkpath(reportDir); end
    if !isdir(figureDir); mkpath(figureDir); end
    metricColumns=String.(vec(F["metricColumns"]))
    allMainMetrics=vcat(F["baselineMetrics"],F["mainMetrics"])
    parameterMetrics=F["parameterMetrics"]
    zeng_write_csv(joinpath(reportDir,"main_metrics.csv"),metricColumns,allMainMetrics)
    zeng_write_csv(joinpath(reportDir,"parameter_comparison.csv"),metricColumns,parameterMetrics)

    orders=Int.(vec(F["orders"])); cutoffs=Float64.(vec(F["cutoffs"]))
    offlineSnr=zeros(length(orders),length(cutoffs))
    offlineGain=zeros(length(orders),length(cutoffs))
    offlineMse=zeros(length(orders),length(cutoffs))
    causalSnr=zeros(length(orders),length(cutoffs))
    for oi in 1:length(orders)
        for ci in 1:length(cutoffs)
            sel=(parameterMetrics[:,1] .== orders[oi]) .& (parameterMetrics[:,2] .== cutoffs[ci]) .& (parameterMetrics[:,3] .== 2) .& (parameterMetrics[:,4] .== 1)
            r=parameterMetrics[sel,:]
            offlineSnr[oi,ci]=r[1,7]; offlineGain[oi,ci]=r[1,9]; offlineMse[oi,ci]=r[1,6]
            sel=(parameterMetrics[:,1] .== orders[oi]) .& (parameterMetrics[:,2] .== cutoffs[ci]) .& (parameterMetrics[:,3] .== 1) .& (parameterMetrics[:,4] .== 1)
            r=parameterMetrics[sel,:]; causalSnr[oi,ci]=r[1,7]
        end
    end
    figParam=TyPlot.figure(; name="Zeng Keran Parameter Comparison", figsize=(11.0,8.2), dpi=100)
    TyPlot.subplot(2,2,1); TyPlot.plot(cutoffs,offlineSnr[1,:],"-o"; linewidth=1.1); TyPlot.hold("on")
    TyPlot.plot(cutoffs,offlineSnr[2,:],"-s"; linewidth=1.1); TyPlot.plot(cutoffs,offlineSnr[3,:],"-^"; linewidth=1.1)
    TyPlot.grid("on"); TyPlot.title("Offline SNR after excluding both edges"); TyPlot.xlabel("Prototype cutoff / Hz"); TyPlot.ylabel("Reconstruction SNR / dB"); TyPlot.legend(["Order 2","Order 4","Order 6"])
    TyPlot.subplot(2,2,2); TyPlot.plot(cutoffs,offlineGain[1,:],"-o"; linewidth=1.1); TyPlot.hold("on")
    TyPlot.plot(cutoffs,offlineGain[2,:],"-s"; linewidth=1.1); TyPlot.plot(cutoffs,offlineGain[3,:],"-^"; linewidth=1.1)
    TyPlot.grid("on"); TyPlot.title("Measured 50 Hz amplitude retention"); TyPlot.xlabel("Prototype cutoff / Hz"); TyPlot.ylabel("Output amplitude / clean amplitude"); TyPlot.legend(["Order 2","Order 4","Order 6"])
    TyPlot.subplot(2,2,3); TyPlot.plot(cutoffs,offlineMse[1,:],"-o"; linewidth=1.1); TyPlot.hold("on")
    TyPlot.plot(cutoffs,offlineMse[2,:],"-s"; linewidth=1.1); TyPlot.plot(cutoffs,offlineMse[3,:],"-^"; linewidth=1.1)
    TyPlot.grid("on"); TyPlot.title("Offline MSE after excluding both edges"); TyPlot.xlabel("Prototype cutoff / Hz"); TyPlot.ylabel("MSE"); TyPlot.legend(["Order 2","Order 4","Order 6"])
    TyPlot.subplot(2,2,4); TyPlot.plot(cutoffs,causalSnr[1,:],"-o"; linewidth=1.1); TyPlot.hold("on")
    TyPlot.plot(cutoffs,causalSnr[2,:],"-s"; linewidth=1.1); TyPlot.plot(cutoffs,causalSnr[3,:],"-^"; linewidth=1.1)
    TyPlot.grid("on"); TyPlot.title("Causal SNR includes uncompensated phase delay"); TyPlot.xlabel("Prototype cutoff / Hz"); TyPlot.ylabel("Reconstruction SNR / dB"); TyPlot.legend(["Order 2","Order 4","Order 6"])
    TyPlot.tightlayout(figParam)
    TyPlot.saveas(figParam,joinpath(figureDir,"filter_parameter_comparison.png"))

    # 排名只对本条给定记录成立，不将观察到的最优值替换小组主参数。
    sel=(parameterMetrics[:,3] .== 2) .& (parameterMetrics[:,4] .== 1)
    offlineTrimMetrics=parameterMetrics[sel,:]
    bestSnr,bestIndex=findmax(offlineTrimMetrics[:,7])
    bestRow=offlineTrimMetrics[bestIndex,:]
    open(joinpath(reportDir,"evaluation_summary.txt"),"w") do summaryId
        println(summaryId,"Zeng Keran digital filtering evaluation")
        println(summaryId,"MWORKS Syslab Julia, shared data/signal_data.mat, no noise regeneration.")
        @printf(summaryId,"Main design: Butterworth prototype order %d, cutoff %.0f Hz.\n",Int(scalar(F["mainOrder"])),scalar(F["mainCutoff"]))
        println(summaryId,"mode: 0=input, 1=causal filter, 2=offline forward-backward filtfilt.")
        @printf(summaryId,"segment: 0=full length, 1=exclude %.3f s at both ends.\n",scalar(F["trimSeconds"]))
        println(summaryId,"SNR uses output-clean reconstruction error and includes amplitude/phase distortion.")
        println(summaryId,"No time alignment or gain compensation is applied.")
        println(summaryId,"Offline processing uses the whole record and has squared magnitude response with doubled effective order.\n")
        for ri in 1:size(allMainMetrics,1)
            r=allMainMetrics[ri,:]
            @printf(summaryId,"mode=%d segment=%d samples=%d MSE=%.10g SNR=%.6f dB gain=%.6f phase=%.6f degree HF_noise_power=%.10g\n",
                Int(r[3]),Int(r[4]),Int(r[5]),r[6],r[7],r[9],r[10],r[16])
        end
        @printf(summaryId,"\nHighest observed offline trimmed SNR among 12 designs: order %d cutoff %.0f Hz, SNR %.6f dB.\n",Int(bestRow[1]),bestRow[2],bestSnr)
        println(summaryId,"This is an exploratory result on one fixed noise record, not a general optimum.")
        println(summaryId,"Lower cutoff reduces noise but can attenuate 50 Hz; higher order sharpens transition and changes causal phase.")
        println(summaryId,"Trimming reduces edge influence but does not eliminate every possible boundary or phase effect.")
        @printf(summaryId,"HF_noise_power sums FFT power above %.0f Hz of filtered(noisy)-filtered(clean), using two-sided Parseval normalization.\n",scalar(F["highFreqThreshold"]))
        println(summaryId,"clean_distortion_MSE measures filtered(clean)-clean separately from the remaining noise.")
        println(summaryId,"Columns theory_gain_f0 and theory_phase_deg are steady-state predictions; measured values use sine/cosine/DC fitting.")
    end
    TyBase.save(joinpath(projectRoot,"data","evaluation_results.mat"),"-mat";
        metricColumns,allMainMetrics,parameterMetrics,orders,cutoffs,offlineSnr,offlineGain,offlineMse,causalSnr,bestRow)
    evaluation=TyBase.load(joinpath(projectRoot,"data","evaluation_results.mat"); toworkspace=false)
    println("Evaluation complete: report/main_metrics.csv and report/parameter_comparison.csv")
    return evaluation
end

function zeng_write_csv(filename,columns,values)
    open(filename,"w") do fid
        for ci in 1:length(columns)
            if ci>1; print(fid,','); end
            print(fid,columns[ci])
        end
        println(fid)
        for ri in 1:size(values,1)
            for ci in 1:size(values,2)
                if ci>1; print(fid,','); end
                @printf(fid,"%.12g",values[ri,ci])
            end
            println(fid)
        end
    end
    return nothing
end
