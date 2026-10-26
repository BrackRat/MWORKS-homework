# Same-input comparison of the former 64-tap FIR design and the delivered IIR.
# Run in MWORKS Syslab Julia, or include from the main entry before its PASS.
# No noise is generated, no persistent directory is changed, and the main
# filter_processing function is not run again by this comparison.
module ZengFIRComparison

import TyBase
import TyMath
import TyPlot
import DSP
using Statistics: mean
using SHA
using Printf

# Load helper definitions only, inside this independent namespace.
Base.include(@__MODULE__, joinpath(@__DIR__, "filter_processing.jl"))

const COMPARISON_FIXTURE_SHA256 = "bacb80248eb0b4e26225b80fc43ee971f88192376af591ce516bd8c16ebe1dd8"
comparison_sha(path) = bytes2hex(SHA.sha256(read(path)))

# Independent windowed-sinc formula, with no DSP design/window function.
# SciPy firwin(64, 0.16) defaults to symmetric Hamming and DC scaling.
function reference_firwin_hamming(numtaps, cutoff, fs)
    center = (numtaps - 1) / 2
    h = zeros(numtaps)
    for k in 0:(numtaps - 1)
        m = k - center
        ideal = m == 0 ? 2 * cutoff / fs : sin(2pi * cutoff * m / fs) / (pi * m)
        window = 0.54 - 0.46 * cos(2pi * k / (numtaps - 1))
        h[k + 1] = ideal * window
    end
    return h ./ sum(h)
end

# Local derivative of phase versus angular frequency, in samples.
# The ratio removes 2pi wrapping between nearby phase values.
function local_group_delay(b, a, frequency, fs; delta_hz=0.001)
    hleft = zeng_response(b, a, frequency - delta_hz, fs)
    hright = zeng_response(b, a, frequency + delta_hz, fs)
    return -angle(hright / hleft) / (4pi * delta_hz / fs)
end

function check_fir_iir_comparison(bfir, inputFile, initialSha, fs, cutoff, f0)
    reference = reference_firwin_hamming(64, cutoff, fs)
    coefficientError = maximum(abs.(bfir - reference))
    symmetryError = maximum(abs.(bfir - reverse(bfir)))
    delaySamples = (length(bfir) - 1) / 2
    delayMeasured = local_group_delay(bfir, [1.0], f0, fs)
    unwrappedPhase = -360 * f0 * delaySamples / fs
    wrappedPhase = mod(unwrappedPhase + 180, 360) - 180
    actualPhase = angle(zeng_response(bfir, [1.0], f0, fs)) * 180 / pi
    phaseMismatch = abs(angle(exp(im * (actualPhase - wrappedPhase) * pi / 180)))
    @assert length(bfir) == 64 "FIR must have 64 taps, hence order 63"
    @assert coefficientError < 1e-13 "FIR does not match independent windowed-sinc design"
    @assert symmetryError < 1e-13 "FIR coefficients are not symmetric"
    @assert abs(sum(bfir) - 1) < 1e-13 "FIR DC gain is not unity"
    @assert delaySamples == 31.5 "Unexpected FIR linear-phase group delay"
    @assert abs(delayMeasured - delaySamples) < 1e-6 "Local phase derivative does not match FIR group delay"
    @assert phaseMismatch < 1e-10 "FIR principal phase does not match wrapped linear phase"
    @assert initialSha == COMPARISON_FIXTURE_SHA256 "Input is not the supplied shared MAT fixture"
    @assert comparison_sha(inputFile) == initialSha "The shared MAT input changed"
    return (; coefficientError, symmetryError, delaySamples, delayMeasured, unwrappedPhase, wrappedPhase)
end

function write_comparison_csv(path, metricColumns, methodNames, metrics, tapCounts, groupDelaySamples, fs)
    open(path, "w") do io
        println(io, join(vcat(["method"], metricColumns,
            ["numerator_taps", "group_delay_f0_samples", "group_delay_f0_ms"]), ','))
        for row in axes(metrics, 1)
            method = fld(row - 1, 2) + 1
            print(io, methodNames[method])
            for value in metrics[row, :]
                @printf(io, ",%.12g", value)
            end
            @printf(io, ",%d,%.12g,%.12g\n", tapCounts[method], groupDelaySamples[method],
                    1000 * groupDelaySamples[method] / fs)
        end
    end
end

function compare_fir_iir(projectRoot=normpath(joinpath(@__DIR__, "..", "..")))
    initialDirectory = pwd()
    inputFile = joinpath(projectRoot, "data", "signal_data.mat")
    resultFile = joinpath(projectRoot, "data", "filter_results.mat")
    initialSha = comparison_sha(inputFile)
    S = TyBase.load(inputFile; toworkspace=false)
    F = TyBase.load(resultFile; toworkspace=false)
    Fs = Float64(scalar(S["Fs"]))
    f0 = Float64(scalar(S["f0"]))
    t = Float64.(vec(S["t"]))
    clean = Float64.(vec(S["cleanSignal"]))
    noisy = Float64.(vec(S["noisySignal"]))
    N = length(noisy)
    cutoff = 80.0
    @assert Fs == 1000 && f0 == 50 && N == 1000 "Unexpected shared experiment parameters"
    @assert vec(F["noisySignal"]) == noisy && vec(F["cleanSignal"]) == clean "IIR results do not use the same input"
    @assert vec(F["t"]) == t && scalar(F["Fs"]) == Fs "IIR result time base differs"
    @assert scalar(F["mainOrder"]) == 4 && scalar(F["mainCutoff"]) == cutoff "Comparison expects the fixed group IIR design"

    # DSP 0.7.10 design.jl uses w*sinc(w*(k-(n-1)/2))*window,
    # normalized by sum(coefs). Its default symmetric hamming(64) is the
    # same coefficient definition as scipy.signal.firwin(64,0.16).
    # This equivalence is a formula/source comparison, not a Python rerun.
    firTaps = 64
    bFir = Float64.(DSP.digitalfilter(DSP.Lowpass(cutoff; fs=Fs),
        DSP.FIRWindow(DSP.hamming(firTaps); scale=true)))
    aFir = [1.0]
    firNoisy = vec(first(TyMath.filter1(bFir, aFir, noisy)))
    firClean = vec(first(TyMath.filter1(bFir, aFir, clean)))
    checks = check_fir_iir_comparison(bFir, inputFile, initialSha, Fs, cutoff, f0)

    bIir = Float64.(vec(F["b"]))
    aIir = Float64.(vec(F["a"]))
    iirCausal = Float64.(vec(F["filteredCausal"]))
    iirCausalClean = Float64.(vec(F["cleanCausal"]))
    iirOffline = Float64.(vec(F["filteredZeroPhase"]))
    iirOfflineClean = Float64.(vec(F["cleanZeroPhase"]))
    methodNames = ["Input", "FIR64_causal", "IIR4_causal", "IIR4_offline"]
    outputs = [noisy, firNoisy, iirCausal, iirOffline]
    cleanOutputs = [clean, firClean, iirCausalClean, iirOfflineClean]
    methodOrders = [0, 63, 4, 4]
    methodModes = [0, 3, 1, 2]
    tapCounts = [1, 64, length(bIir), length(bIir)]
    hf0Fir = zeng_response(bFir, aFir, f0, Fs)
    hf0Iir = zeng_response(bIir, aIir, f0, Fs)
    theoryHf0 = [complex(1.0), hf0Fir, hf0Iir, complex(abs(hf0Iir)^2)]
    groupDelaySamples = [0.0, checks.delaySamples, local_group_delay(bIir, aIir, f0, Fs), 0.0]
    maxPoleIir = maximum(abs.(TyMath.roots(aIir)))
    poleRadii = [0.0, 0.0, maxPoleIir, maxPoleIir]
    metricColumns = String.(vec(F["metricColumns"]))
    comparisonMetrics = zeros(8, 20)
    for method in 1:4
        @assert length(outputs[method]) == N && all(isfinite, outputs[method]) "Invalid comparison output"
        for segment in 0:1
            idx = segment == 0 ? (1:N) : (51:950)
            row = (method - 1) * 2 + segment + 1
            comparisonMetrics[row, :] = zeng_metrics(methodOrders[method], method == 1 ? 0.0 : cutoff,
                methodModes[method], segment, Fs, f0, t[idx], clean[idx], noisy[idx],
                outputs[method][idx], cleanOutputs[method][idx], theoryHf0[method], poleRadii[method], 100.0)
        end
    end
    @assert all(isfinite, comparisonMetrics) "Nonfinite comparison metric"

    figureDir = joinpath(projectRoot, "figures", "filter")
    reportDir = joinpath(projectRoot, "report")
    testDir = joinpath(projectRoot, "tests")
    mkpath(figureDir); mkpath(reportDir); mkpath(testDir)

    # One consistent y scale and two consistent time ranges for every method.
    figTime = TyPlot.figure(; name="Same input FIR and IIR time comparison", figsize=(14.0, 11.5), dpi=120)
    displayNames = ["Original noisy input", "FIR: 64 taps, causal", "IIR: order 4, causal", "IIR: offline forward-backward"]
    colors = Any[[0.65,0.65,0.65], "green", "blue", "red"]
    amplitudeLimit = max(2.0, 1.05 * maximum(abs.(noisy)))
    for method in 1:4, column in 1:2
        TyPlot.subplot(4, 2, (method - 1) * 2 + column)
        TyPlot.plot(t, outputs[method]; color=colors[method], linewidth=0.85)
        TyPlot.hold("on")
        TyPlot.plot(t, clean, "k--"; linewidth=0.8)
        TyPlot.xlim(column == 1 ? [0.0, 1.0] : [0.0, 0.2])
        TyPlot.ylim([-amplitudeLimit, amplitudeLimit])
        TyPlot.grid("on")
        TyPlot.title(displayNames[method] * (column == 1 ? "  full 1 s" : "  first 0.2 s"); fontsize=11)
        TyPlot.xlabel("Time / s"); TyPlot.ylabel("Amplitude")
        TyPlot.legend([methodNames[method], "Clean reference"])
    end
    TyPlot.tightlayout(figTime)
    TyPlot.saveas(figTime, joinpath(figureDir, "fir_iir_time_comparison.png"))

    freq, cleanAmplitude = zeng_spectrum(clean, Fs)
    amplitudes = [zeng_spectrum(output, Fs)[2] for output in outputs]
    responseFrequency = collect(range(0.0, 250.0; length=1501))
    firResponse = [zeng_response(bFir, aFir, f, Fs) for f in responseFrequency]
    iirResponse = [zeng_response(bIir, aIir, f, Fs) for f in responseFrequency]
    gdFrequency = collect(1.0:0.5:70.0)
    firGroupDelay = fill(checks.delaySamples, length(gdFrequency))
    iirGroupDelay = [local_group_delay(bIir, aIir, f, Fs) for f in gdFrequency]
    figSpectrum = TyPlot.figure(; name="Same FFT spectrum response and group delay", figsize=(14.0, 9.0), dpi=120)
    TyPlot.subplot(2, 2, 1)
    TyPlot.plot(freq, amplitudes[1]; color=[0.65, 0.65, 0.65]); TyPlot.hold("on")
    for method in 2:4
        TyPlot.plot(freq, amplitudes[method]; color=colors[method], linewidth=1.0)
    end
    TyPlot.plot(freq, cleanAmplitude, "k--")
    TyPlot.xlim([0.0, 150.0]); TyPlot.grid("on")
    TyPlot.title("Same single-sided FFT normalization"; fontsize=11)
    TyPlot.xlabel("Frequency / Hz"); TyPlot.ylabel("Amplitude")
    TyPlot.legend(vcat(methodNames, ["Clean reference"]))

    TyPlot.subplot(2, 2, 2)
    for method in 1:4
        TyPlot.plot(freq, 20 .* log10.(max.(amplitudes[method], 1e-10)); color=colors[method], linewidth=0.9)
        TyPlot.hold("on")
    end
    TyPlot.xlim([0.0, Fs/2]); TyPlot.ylim([-100.0, 5.0]); TyPlot.grid("on")
    TyPlot.title("FFT amplitude in dB relative to amplitude 1"; fontsize=11)
    TyPlot.xlabel("Frequency / Hz"); TyPlot.ylabel("Amplitude / dB")
    TyPlot.legend(methodNames)

    TyPlot.subplot(2, 2, 3)
    TyPlot.plot(responseFrequency, 20 .* log10.(max.(abs.(firResponse), 1e-12)), "g"; linewidth=1.0); TyPlot.hold("on")
    TyPlot.plot(responseFrequency, 20 .* log10.(max.(abs.(iirResponse), 1e-12)), "b"; linewidth=1.0)
    TyPlot.plot(responseFrequency, 40 .* log10.(max.(abs.(iirResponse), 1e-12)), "r"; linewidth=1.0)
    TyPlot.xlim([0.0, 150.0]); TyPlot.ylim([-80.0, 5.0]); TyPlot.grid("on")
    TyPlot.title("80 Hz cutoff has different FIR and IIR definitions"; fontsize=11)
    TyPlot.xlabel("Frequency / Hz"); TyPlot.ylabel("Steady-state gain / dB")
    TyPlot.legend(["FIR 64 taps", "IIR single pass", "IIR forward-backward"])

    TyPlot.subplot(2, 2, 4)
    TyPlot.plot(gdFrequency, 1000 .* firGroupDelay ./ Fs, "g"; linewidth=1.0); TyPlot.hold("on")
    TyPlot.plot(gdFrequency, 1000 .* iirGroupDelay ./ Fs, "b"; linewidth=1.0)
    TyPlot.plot(gdFrequency, zeros(length(gdFrequency)), "r--"; linewidth=1.0)
    TyPlot.xlim([0.0, 70.0]); TyPlot.grid("on")
    TyPlot.title("Group delay in the passband, not wrapped phase"; fontsize=11)
    TyPlot.xlabel("Frequency / Hz"); TyPlot.ylabel("Group delay / ms")
    TyPlot.legend(["FIR: 31.5 ms", "IIR causal", "IIR offline: zero phase"])
    TyPlot.tightlayout(figSpectrum)
    TyPlot.saveas(figSpectrum, joinpath(figureDir, "fir_iir_spectrum_response.png"))

    @assert comparison_sha(inputFile) == initialSha "The shared MAT input changed during plotting"
    @assert pwd() == initialDirectory "The comparison changed the persistent working directory"
    write_comparison_csv(joinpath(reportDir, "fir_iir_comparison.csv"), metricColumns, methodNames,
        comparisonMetrics, tapCounts, groupDelaySamples, Fs)
    cutoffGains = [abs(zeng_response(bFir, aFir, cutoff, Fs)),
        abs(zeng_response(bIir, aIir, cutoff, Fs)), abs(zeng_response(bIir, aIir, cutoff, Fs))^2]
    TyBase.save(joinpath(projectRoot, "data", "fir_iir_comparison.mat"), "-mat";
        Fs, f0, N, t, clean, noisy, bFir, aFir, firNoisy, firClean, methodNames, methodOrders,
        methodModes, tapCounts, groupDelaySamples, metricColumns, comparisonMetrics, cutoffGains,
        responseFrequency, firResponse, iirResponse, gdFrequency, firGroupDelay, iirGroupDelay)

    open(joinpath(reportDir, "fir_iir_comparison_summary.txt"), "w") do io
        println(io, "MWORKS Syslab Julia same-input FIR and IIR comparison")
        println(io, "Input SHA-256: ", initialSha)
        println(io, "The FIR design matches scipy.signal.firwin(64,0.16) by source and independent windowed-sinc coefficient definition.")
        println(io, "It is a 63rd-order, 64-tap symmetric Hamming FIR with unity DC gain; the former comment calling it order 64 is incorrect.")
        @printf(io, "FIR group delay = %.1f samples = %.1f ms at Fs=%.0f Hz.\n", checks.delaySamples, 1000*checks.delaySamples/Fs, Fs)
        @printf(io, "At %.0f Hz: FIR unwrapped linear phase = %.6f degree; principal wrapped phase = %.6f degree.\n", f0, checks.unwrappedPhase, checks.wrappedPhase)
        println(io, "A principal phase of +153 degrees is the wrapped representation of -567 degrees at 50 Hz, not a negative group delay or a 31.5-sample phase estimate.")
        @printf(io, "At 80 Hz: FIR %.6f dB; causal Butterworth %.6f dB; forward-backward Butterworth %.6f dB.\n", 20*log10(cutoffGains[1]), 20*log10(cutoffGains[2]), 20*log10(cutoffGains[3]))
        println(io, "FIR firwin cutoff is approximately the half-amplitude (-6 dB) point; Butterworth cutoff is the half-power (-3 dB) point for one pass.")
        println(io, "The same numeric cutoff of 80 Hz does not impose the same transition band, attenuation, or computational cost.")
        println(io, "All four methods use the same existing MAT record, the same time axis, and the same FFT amplitude normalization.")
        println(io, "segment 0 uses all 1000 samples; segment 1 uses samples 51:950, excluding 0.05 s at each end.")
        println(io, "SNR and MSE compare output directly with the unshifted clean signal. They include delay and amplitude distortion; no delay or gain correction is applied.")
        println(io, "Do not rank FIR versus IIR using these uncompensated SNR values alone. Inspect remaining-noise power, clean-signal distortion, frequency response, latency, and processing mode together.")
        println(io, "Do not infer causal-filter superiority from a comparison with noncausal forward-backward IIR; the latter uses future samples, squared magnitude response, and doubled effective order.")
        println(io, "The former Python script re-generated unseeded noise, plotted a full 1 s, and used Welch PSD with nperseg=256; its graph is not a point-for-point reproduction of this shared-MAT experiment.")
        println(io, "Welch PSD uses power per Hz and segmented averaging; this figure uses FFT amplitude with 1 Hz bins. Its vertical values and peak shapes should not be read on the same scale.")
        for method in 1:4, segment in 0:1
            r = comparisonMetrics[(method-1)*2+segment+1, :]
            @printf(io, "%s segment=%d MSE=%.10g SNR=%.6f dB residual_noise_power=%.10g clean_distortion_MSE=%.10g measured_phase=%.6f degree group_delay=%.6f ms\n",
                methodNames[method], segment, r[6], r[7], r[17], r[18], r[10], 1000*groupDelaySamples[method]/Fs)
        end
    end
    open(joinpath(testDir, "fir_iir_comparison_checks.txt"), "w") do io
        println(io, "PASS MWORKS Syslab Julia FIR and IIR comparison checks")
        println(io, "PASS same original shared MAT SHA-256: ", initialSha)
        println(io, "PASS all four comparison methods use the same stored input; noise was not regenerated")
        println(io, "PASS FIR length 64, order 63, symmetric coefficients, and unity DC gain")
        @printf(io, "PASS independent windowed-sinc coefficient maximum error %.12g\n", checks.coefficientError)
        @printf(io, "PASS coefficient symmetry maximum error %.12g\n", checks.symmetryError)
        @printf(io, "PASS phase-derivative group delay %.12g samples; expected 31.5 samples\n", checks.delayMeasured)
        println(io, "PASS FIR linear phase -567 degree at 50 Hz is equivalent to principal phase +153 degree")
        println(io, "PASS finite equal-length outputs, eight metric rows, same FFT normalization, and persistent directory preserved")
    end
    println("Same-input comparison complete: report/fir_iir_comparison.csv and two fir_iir PNG figures.")
    return (; methodNames, comparisonMetrics, groupDelaySamples, checks)
end

# Also works when included from the main entry; it never includes that entry.
Base.invokelatest(compare_fir_iir)

end # module ZengFIRComparison
