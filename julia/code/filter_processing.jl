import TyBase
import TyMath
import TyPlot
import DSP
using Statistics: mean
using LinearAlgebra
using Printf

# MAT 的数值标量可能表示为 Number 或单元素数组，统一显式取标量。
if !isdefined(@__MODULE__, :scalar)
    scalar(x) = x isa Number ? x : only(x)
end

function filter_processing(projectRoot = normpath(joinpath(@__DIR__, "..", "..")))
    # 曾科然 数字滤波模块  MWORKS Syslab Julia 同名适配
    # 直接读取小组数据。filter 为因果处理；filtfilt 为离线双向处理。
    # filtfilt 的稳态幅频响应为 |H|^2，等效阶数加倍，不能用于实时处理。
    # MImport/TySignalProcessing 未授权，仅设计与双向计算使用已安装的 DSP。
    configModule = Module(:ZengKeranConfig)
    config = Base.include(configModule, joinpath(@__DIR__, "config.jl"))
    configuredFs = config.Fs
    configuredF0 = config.f0
    mainOrder = Int(config.filterOrder)
    mainCutoff = config.cutoffFreq
    inputFile = joinpath(projectRoot, "data", "signal_data.mat")
    @assert isfile(inputFile) "Missing data/signal_data.mat"
    S = TyBase.load(inputFile; toworkspace=false)
    Fs = Float64(scalar(S["Fs"]))
    f0 = Float64(scalar(S["f0"]))
    t = Float64.(vec(S["t"]))
    cleanSignal = Float64.(vec(S["cleanSignal"]))
    noisySignal = Float64.(vec(S["noisySignal"]))
    N = length(t)
    noise = noisySignal - cleanSignal
    @assert Fs == configuredFs && f0 == configuredF0 "config and data parameters disagree"
    @assert N == Int(scalar(S["N"])) && length(cleanSignal) == N && length(noisySignal) == N "Invalid vector lengths"
    @assert all(isfinite, cleanSignal) && all(isfinite, noisySignal) "Nonfinite input"
    @assert maximum(abs.(diff(t) .- 1/Fs)) < 1e-10 "Time axis does not match Fs"
    @assert mainCutoff > f0 && mainCutoff < Fs/2 "Invalid cutoff frequency"
    if haskey(S, "noise")
        @assert maximum(abs.(noise - vec(S["noise"]))) < 1e-10 "Input signal does not equal clean plus noise"
    end
    trimSeconds = 0.05
    trimSamples = round(Int, trimSeconds * Fs)
    @assert N > 2*trimSamples + 10 "Record too short for edge exclusion"
    trimIndices = collect((trimSamples+1):(N-trimSamples))
    highFreqThreshold = 100
    @assert highFreqThreshold < Fs/2 "High frequency threshold must be below Nyquist"
    dataDir = joinpath(projectRoot, "data")
    figureDir = joinpath(projectRoot, "figures", "filter")
    reportDir = joinpath(projectRoot, "report")
    if !isdir(figureDir); mkpath(figureDir); end
    if !isdir(reportDir); mkpath(reportDir); end

    # 20 个固定数值列。mode: 0=input, 1=causal, 2=offline zero phase。
    # segment: 0=full record, 1=exclude 0.05 s at both ends。
    metricColumns = ["order", "cutoff_Hz", "mode", "segment", "N_eval",
        "MSE", "SNR_dB", "SNR_gain_dB", "measured_gain_f0", "measured_phase_deg",
        "theory_gain_f0", "theory_gain_dB", "theory_phase_deg", "max_pole_radius", "stable",
        "HF_noise_power", "noise_power", "clean_distortion_MSE", "HF_error_power", "error_power"]
    baselineMetrics = zeros(2, 20)
    for segment in 0:1
        if segment == 0; idx = 1:N; else; idx = trimIndices; end
        baselineMetrics[segment+1, :] = zeng_metrics(0, 0, 0, segment, Fs, f0, t[idx],
            cleanSignal[idx], noisySignal[idx], noisySignal[idx], cleanSignal[idx], 1, 0, highFreqThreshold)
    end
    if haskey(S, "snrBefore")
        @assert abs(baselineMetrics[1,7] - scalar(S["snrBefore"])) < 1e-6 "Stored SNR does not match input data"
    end

    p = DSP.PolynomialRatio(DSP.digitalfilter(DSP.Lowpass(mainCutoff; fs=Fs), DSP.Butterworth(mainOrder)))
    b = Float64.(DSP.coefb(p))
    a = Float64.(DSP.coefa(p))
    filteredCausal = vec(first(TyMath.filter1(b, a, noisySignal)))
    filteredZeroPhase = DSP.filtfilt(p, noisySignal)
    cleanCausal = vec(first(TyMath.filter1(b, a, cleanSignal)))
    cleanZeroPhase = DSP.filtfilt(p, cleanSignal)
    noiseCausal = filteredCausal - cleanCausal
    noiseZeroPhase = filteredZeroPhase - cleanZeroPhase
    mainPoles = vec(TyMath.roots(a))
    mainMaxPoleRadius = maximum(abs.(mainPoles))
    @assert mainMaxPoleRadius < 1 "Main filter is unstable"
    @assert all(isfinite, filteredCausal) && all(isfinite, filteredZeroPhase) "Nonfinite filter output"
    mainHf0 = zeng_response(b, a, f0, Fs)
    mainMetrics = zeros(4, 20)
    for mode in 1:2
        if mode == 1
            y = filteredCausal; yc = cleanCausal; h0 = mainHf0
        else
            y = filteredZeroPhase; yc = cleanZeroPhase; h0 = abs(mainHf0)^2
        end
        for segment in 0:1
            if segment == 0; idx = 1:N; else; idx = trimIndices; end
            row = (mode-1)*2 + segment+1
            mainMetrics[row, :] = zeng_metrics(mainOrder, mainCutoff, mode, segment, Fs, f0, t[idx],
                cleanSignal[idx], noisySignal[idx], y[idx], yc[idx], h0, mainMaxPoleRadius, highFreqThreshold)
        end
    end

    # 同一条噪声记录上比较 12 组参数，2 种处理，2 个评价区间。
    orders = [2, 4, 6]
    cutoffs = [60, 80, 100, 120]
    parameterMetrics = zeros(length(orders)*length(cutoffs)*4, 20)
    row = 0
    for oi in 1:length(orders)
        for ci in 1:length(cutoffs)
            order = orders[oi]; cutoff = cutoffs[ci]
            @assert cutoff < Fs/2 "Sweep cutoff must be below Nyquist"
            ps = DSP.PolynomialRatio(DSP.digitalfilter(DSP.Lowpass(cutoff; fs=Fs), DSP.Butterworth(order)))
            bs = Float64.(DSP.coefb(ps)); as_ = Float64.(DSP.coefa(ps))
            poleRadius = maximum(abs.(TyMath.roots(as_)))
            @assert poleRadius < 1 "Unstable filter in parameter sweep"
            hs = zeng_response(bs, as_, f0, Fs)
            for mode in 1:2
                if mode == 1
                    y = vec(first(TyMath.filter1(bs, as_, noisySignal)))
                    yc = vec(first(TyMath.filter1(bs, as_, cleanSignal))); h0 = hs
                else
                    y = DSP.filtfilt(ps, noisySignal); yc = DSP.filtfilt(ps, cleanSignal); h0 = abs(hs)^2
                end
                @assert all(isfinite, y) "Nonfinite sweep output"
                for segment in 0:1
                    if segment == 0; idx = 1:N; else; idx = trimIndices; end
                    row += 1
                    parameterMetrics[row, :] = zeng_metrics(order, cutoff, mode, segment, Fs, f0, t[idx],
                        cleanSignal[idx], noisySignal[idx], y[idx], yc[idx], h0, poleRadius, highFreqThreshold)
                end
            end
        end
    end

    freqAxisSingle, cleanAmpSingle = zeng_spectrum(cleanSignal, Fs)
    unused, noisyAmpSingle = zeng_spectrum(noisySignal, Fs)
    unused, causalAmpSingle = zeng_spectrum(filteredCausal, Fs)
    unused, zeroPhaseAmpSingle = zeng_spectrum(filteredZeroPhase, Fs)
    # freqz(b,a,2048) 的默认网格为 [0,pi)，DSP.freqresp 的单位是 rad/sample。
    responseW = collect(0:2047) .* (pi/2048)
    responseH = DSP.freqresp(p, responseW)
    responseFrequency = responseW .* (Fs/(2*pi))
    responseSingleDB = 20 .* log10.(max.(abs.(responseH), 1e-12))
    responseDoubleDB = 40 .* log10.(max.(abs.(responseH), 1e-12))
    responsePhaseDegrees = vec(TyMath.unwrap(angle.(responseH))) .* (180/pi)

    # 原 M 版本的窗口 Position 用 TyPlot 文档支持的 figsize/dpi 保持图像尺寸。
    figTime = TyPlot.figure(; name="Zeng Keran Time Comparison", figsize=(11.0,8.2), dpi=100)
    TyPlot.subplot(3,1,1); TyPlot.plot(t,noisySignal; color=[0.65,0.65,0.65]); TyPlot.hold("on")
    TyPlot.plot(t,cleanSignal,"k"; linewidth=1.2); TyPlot.grid("on"); TyPlot.xlim([0,0.2])
    TyPlot.title("Input: original and noisy signal"); TyPlot.xlabel("Time / s"); TyPlot.ylabel("Amplitude"); TyPlot.legend(["Noisy","Clean"])
    TyPlot.subplot(3,1,2); TyPlot.plot(t,filteredCausal,"b"; linewidth=1.1); TyPlot.hold("on")
    TyPlot.plot(t,cleanSignal,"k--"); TyPlot.grid("on"); TyPlot.xlim([0,0.2])
    TyPlot.title("Causal filter: phase delay is retained"); TyPlot.xlabel("Time / s"); TyPlot.ylabel("Amplitude"); TyPlot.legend(["Causal","Clean"])
    TyPlot.subplot(3,1,3); TyPlot.plot(t,filteredZeroPhase,"r"; linewidth=1.1); TyPlot.hold("on")
    TyPlot.plot(t,cleanSignal,"k--"); TyPlot.grid("on"); TyPlot.xlim([0,0.2])
    TyPlot.title("Offline filtfilt: zero phase, squared magnitude response"); TyPlot.xlabel("Time / s"); TyPlot.ylabel("Amplitude"); TyPlot.legend(["Offline","Clean"])
    TyPlot.tightlayout(figTime)
    TyPlot.saveas(figTime,joinpath(figureDir,"filter_time_comparison.png"))

    figSpectrum = TyPlot.figure(; name="Zeng Keran Spectrum Comparison", figsize=(11.0,7.6), dpi=100)
    TyPlot.subplot(2,1,1); TyPlot.plot(freqAxisSingle,noisyAmpSingle; color=[0.65,0.65,0.65]); TyPlot.hold("on")
    TyPlot.plot(freqAxisSingle,causalAmpSingle,"b"); TyPlot.plot(freqAxisSingle,zeroPhaseAmpSingle,"r")
    TyPlot.plot(freqAxisSingle,cleanAmpSingle,"k--"); TyPlot.grid("on"); TyPlot.xlim([0,150])
    TyPlot.title("Single-sided amplitude spectrum"); TyPlot.xlabel("Frequency / Hz"); TyPlot.ylabel("Amplitude"); TyPlot.legend(["Noisy","Causal","Offline","Clean"])
    TyPlot.subplot(2,1,2); TyPlot.plot(freqAxisSingle,20 .* log10.(max.(noisyAmpSingle,1e-10)); color=[0.65,0.65,0.65]); TyPlot.hold("on")
    TyPlot.plot(freqAxisSingle,20 .* log10.(max.(causalAmpSingle,1e-10)),"b")
    TyPlot.plot(freqAxisSingle,20 .* log10.(max.(zeroPhaseAmpSingle,1e-10)),"r")
    TyPlot.grid("on"); TyPlot.xlim([0,Fs/2]); TyPlot.ylim([-100,5])
    TyPlot.title("Spectrum over full Nyquist band"); TyPlot.xlabel("Frequency / Hz"); TyPlot.ylabel("Amplitude / dB"); TyPlot.legend(["Noisy","Causal","Offline"])
    TyPlot.tightlayout(figSpectrum)
    TyPlot.saveas(figSpectrum,joinpath(figureDir,"filter_spectrum_comparison.png"))

    figResponse = TyPlot.figure(; name="Zeng Keran Filter Response", figsize=(11.0,7.6), dpi=100)
    TyPlot.subplot(2,1,1); TyPlot.plot(responseFrequency,responseSingleDB,"b"; linewidth=1.1); TyPlot.hold("on")
    TyPlot.plot(responseFrequency,responseDoubleDB,"r"; linewidth=1.1); TyPlot.grid("on"); TyPlot.xlim([0,250]); TyPlot.ylim([-100,5])
    TyPlot.title(@sprintf("Butterworth prototype: order %d, cutoff %.0f Hz",mainOrder,mainCutoff))
    TyPlot.xlabel("Frequency / Hz"); TyPlot.ylabel("Gain / dB"); TyPlot.legend(["Single pass H","Offline |H|^2"])
    TyPlot.subplot(2,1,2); TyPlot.plot(responseFrequency,responsePhaseDegrees,"b"); TyPlot.hold("on")
    TyPlot.plot(responseFrequency,zeros(length(responseFrequency)),"r--"); TyPlot.grid("on"); TyPlot.xlim([0,250])
    TyPlot.title("Steady-state phase response"); TyPlot.xlabel("Frequency / Hz"); TyPlot.ylabel("Phase / degree"); TyPlot.legend(["Causal","Offline zero phase"])
    TyPlot.tightlayout(figResponse)
    TyPlot.saveas(figResponse,joinpath(figureDir,"filter_frequency_response.png"))

    figPhase = TyPlot.figure(; name="Zeng Keran Phase and Distortion", figsize=(11.0,7.6), dpi=100)
    TyPlot.subplot(2,1,1); TyPlot.plot(t,cleanSignal,"k"; linewidth=1.2); TyPlot.hold("on")
    TyPlot.plot(t,cleanCausal,"b"); TyPlot.plot(t,cleanZeroPhase,"r--"); TyPlot.grid("on"); TyPlot.xlim([0.1,0.2])
    TyPlot.title("Filtering the clean component isolates amplitude and phase distortion")
    TyPlot.xlabel("Time / s"); TyPlot.ylabel("Amplitude"); TyPlot.legend(["Clean input","Causal clean output","Offline clean output"])
    TyPlot.subplot(2,1,2); TyPlot.plot(t,filteredCausal-cleanSignal,"b"); TyPlot.hold("on")
    TyPlot.plot(t,filteredZeroPhase-cleanSignal,"r"); TyPlot.grid("on"); TyPlot.xlim([0,0.2])
    TyPlot.title("Reconstruction error includes remaining noise and signal distortion")
    TyPlot.xlabel("Time / s"); TyPlot.ylabel("Output minus clean"); TyPlot.legend(["Causal error","Offline error"])
    TyPlot.tightlayout(figPhase)
    TyPlot.saveas(figPhase,joinpath(figureDir,"filter_phase_distortion.png"))

    # 独立物理检查：奇数长度最高正频点、偶数长度 Nyquist 幅值应为 1。
    fTest,aTest = zeng_spectrum(cos.(2*pi*4 .* collect(0:8) ./ 9),Fs)
    @assert abs(aTest[end]-1) < 1e-10 "Odd length spectrum scaling failed"
    fTest,aTest = zeng_spectrum(cos.(pi .* collect(0:7)),Fs)
    @assert abs(aTest[end]-1) < 1e-10 "Nyquist scaling failed"
    @assert mainMetrics[4,6] < baselineMetrics[2,6] "Main offline filter did not reduce trimmed MSE"
    @assert length(filteredCausal)==N && length(filteredZeroPhase)==N "Output length changed"
    @assert all(parameterMetrics[:,15] .== 1) "Pole stability check failed"

    # 通过所有验收后才保存数值结果；入口的 run_status.txt 记录整次运行状态。
    TyBase.save(joinpath(dataDir,"filter_results.mat"),"-mat";
        Fs,f0,N,t,cleanSignal,noisySignal,noise,mainOrder,mainCutoff,b,a,mainPoles,mainMaxPoleRadius,mainHf0,
        filteredCausal,filteredZeroPhase,cleanCausal,cleanZeroPhase,noiseCausal,noiseZeroPhase,
        trimSeconds,trimSamples,trimIndices,highFreqThreshold,metricColumns,baselineMetrics,mainMetrics,orders,cutoffs,parameterMetrics,
        freqAxisSingle,cleanAmpSingle,noisyAmpSingle,causalAmpSingle,zeroPhaseAmpSingle,
        responseFrequency,responseSingleDB,responseDoubleDB,responsePhaseDegrees)

    open(joinpath(reportDir,"mworks_checks.txt"),"w") do logId
        println(logId,"MWORKS Syslab Julia digital filter checks")
        @printf(logId,"Input: %s\n",inputFile)
        println(logId,"PASS same stored noisy signal used; noise was not regenerated")
        @printf(logId,"PASS Fs=%.0f Hz; f0=%.0f Hz; N=%d; input/config agreement\n",Fs,f0,N)
        println(logId,"PASS finite outputs, equal length, stable poles for all 12 parameter designs")
        println(logId,"PASS odd N and even Nyquist single-sided amplitude calibration")
        println(logId,"PASS offline trimmed MSE is below input trimmed MSE")
        @printf(logId,"Main filter: prototype order=%d, cutoff=%.0f Hz, max pole radius=%.12f\n",mainOrder,mainCutoff,mainMaxPoleRadius)
        println(logId,"Offline filtfilt is noncausal, has |H|^2 response and doubled effective order.")
        println(logId,"No delay alignment, amplitude correction, or parameter retuning is applied to reported SNR/MSE.")
        println(logId,"SNR=10*log10(mean(clean^2)/mean((output-clean)^2)); includes signal distortion.")
        @printf(logId,"Trimmed evaluation excludes %d samples (%.3f s) at each end for every method.\n",trimSamples,trimSeconds)
        @printf(logId,"HF_noise_power is two-sided Parseval power above %.0f Hz of output-filter(clean).\n",highFreqThreshold)
        println(logId,"Measured f0 gain/phase use least-squares sine/cosine/DC fits; theoretical gain is separate.")
        @printf(logId,"Input SNR full=%.9f dB; offline SNR full=%.9f dB; offline SNR trimmed=%.9f dB\n",baselineMetrics[1,7],mainMetrics[3,7],mainMetrics[4,7])
    end
    @printf("Digital filtering complete. Saved %s\n",joinpath(dataDir,"filter_results.mat"))
    @printf("Input SNR %.4f dB; offline full %.4f dB; offline trimmed %.4f dB\n",baselineMetrics[1,7],mainMetrics[3,7],mainMetrics[4,7])
    filterResults = TyBase.load(joinpath(dataDir,"filter_results.mat"); toworkspace=false)
    return filterResults
end

function zeng_response(b,a,f,Fs)
    w = 2*pi*f/Fs
    h = sum(vec(b) .* exp.(-im*w .* collect(0:(length(b)-1)))) / sum(vec(a) .* exp.(-im*w .* collect(0:(length(a)-1))))
    return h
end

function zeng_metrics(order,cutoff,mode,segment,Fs,f0,t,x,input,y,yClean,h0,poleRadius,hf)
    x=vec(x); input=vec(input); y=vec(y); yClean=vec(yClean); t=vec(t)
    L=length(x); error=y-x; inputError=input-x; outputNoise=y-yClean
    mse=mean(error.^2); baseMse=mean(inputError.^2); sp=mean(x.^2)
    snr=10*log10(sp/max(mse,floatmin(Float64))); baseSnr=10*log10(sp/max(baseMse,floatmin(Float64)))
    basis=hcat(sin.(2*pi*f0 .* t),cos.(2*pi*f0 .* t),ones(L))
    cx=basis\x; cy=basis\y
    gain=sqrt(cy[1]^2+cy[2]^2)/sqrt(cx[1]^2+cx[2]^2)
    phase=angle(exp(im*(atan(cy[2],cy[1])-atan(cx[2],cx[1]))))*180/pi
    hfNoise=zeng_hf_power(outputNoise,Fs,hf); hfError=zeng_hf_power(error,Fs,hf)
    row=[order,cutoff,mode,segment,L,mse,snr,snr-baseSnr,gain,phase,abs(h0),
        20*log10(max(abs(h0),floatmin(Float64))),angle(h0)*180/pi,poleRadius,Float64(poleRadius<1),
        hfNoise,mean(outputNoise.^2),mean((yClean-x).^2),hfError,mse]
    return row
end

function zeng_hf_power(x,Fs,threshold)
    L=length(x); k=collect(0:(L-1)); foldedFrequency=min.(k,L .- k) .* (Fs/L)
    X=vec(TyMath.ty_fft(vec(x))); mask=foldedFrequency .> threshold
    power=sum(abs2.(X[mask]))/(L^2)
    return power
end

function zeng_spectrum(x,Fs)
    L=length(x); X=vec(TyMath.ty_fft(vec(x))); M=fld(L,2)+1
    amplitude=abs.(X[1:M]) ./ L
    if rem(L,2)==0
        if M>2; amplitude[2:(M-1)] .*= 2; end
    else
        if M>1; amplitude[2:M] .*= 2; end
    end
    frequency=collect(0:(M-1)) .* (Fs/L)
    return frequency,amplitude
end
