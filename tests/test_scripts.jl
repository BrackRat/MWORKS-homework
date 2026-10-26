# Script-level acceptance checks for the MWORKS Syslab Julia implementation.
# Run with the same Syslab Julia 1.10 environment as the delivered scripts.
# This file deliberately does not include or execute run_zengkeran.jl.
# The complete entry point is a separate end-to-end acceptance step.
module ZengKeranScriptTests

using Test
using SHA
using Statistics
import TyMath
import TyBase

const PACKAGE_ROOT = normpath(joinpath(@__DIR__, ".."))
const CODE_DIR = joinpath(PACKAGE_ROOT, "julia", "code")
const FIXTURE_SHA256 = "bacb80248eb0b4e26225b80fc43ee971f88192376af591ce516bd8c16ebe1dd8"

as_scalar(x) = x isa Number ? x : only(x)
as_vector(x) = vec(Float64.(x))
file_sha256(path) = bytes2hex(SHA.sha256(read(path)))
source_call(name::Symbol, args...) = Base.invokelatest(getfield(@__MODULE__, name), args...)

function contains_parse_failure(node)
    node isa Expr || return false
    node.head in (:error, :incomplete) && return true
    return any(contains_parse_failure, node.args)
end

# Independent direct-form difference equation with zero initial conditions.
# It uses neither TyMath.filter1 nor DSP.filt, and works for a[1] != 1.
function reference_causal_filter(b, a, x)
    bv, av, xv = as_vector(b), as_vector(a), as_vector(x)
    av[1] != 0 || error("The reference denominator must have nonzero a[1]")
    y = zeros(length(xv))
    for n in eachindex(xv)
        numerator = 0.0
        feedback = 0.0
        for k in eachindex(bv)
            i = n - k + 1
            i >= 1 && (numerator += bv[k] * xv[i])
        end
        for k in 2:length(av)
            i = n - k + 1
            i >= 1 && (feedback += av[k] * y[i])
        end
        y[n] = (numerator - feedback) / av[1]
    end
    return y
end

# Analytic magnitude of a digital Butterworth lowpass obtained by a
# bilinear transform with cutoff prewarping. This does not call DSP design.
function analytic_butterworth_magnitude(f, order, cutoff, fs)
    ratio = tan(pi * f / fs) / tan(pi * cutoff / fs)
    return inv(sqrt(1 + ratio^(2 * order)))
end

function read_numeric_csv(path)
    lines = readlines(path)
    header = split(lines[1], ',')
    body = filter(line -> !isempty(strip(line)), lines[2:end])
    values = zeros(length(body), length(header))
    for (i, line) in enumerate(body)
        fields = split(line, ',')
        length(fields) == length(header) || error("CSV column count changed at row $i")
        values[i, :] = parse.(Float64, fields)
    end
    return header, values
end

function run_script_tests()
    test_dir = @__DIR__
    log_path = joinpath(test_dir, "script_test_results.txt")
    input_path = joinpath(PACKAGE_ROOT, "data", "signal_data.mat")
    previous_pwd = pwd()
    initial_sha = file_sha256(input_path)
    try
        open(log_path, "w") do log
            redirect_stdout(log) do
                println("MWORKS Syslab Julia script-level acceptance tests")
                println("Julia version: ", VERSION)
                println("Input fixture SHA-256: ", initial_sha)
                println("M-language execution comparison is unavailable without MImport authorization.")
                println("These tests use independent equations, physical invariants, and the supplied MAT fixture.")

                @testset "Script-level acceptance" begin
                    @testset "All four scripts parse without executing the entry point" begin
                        for filename in ("config.jl", "filter_processing.jl", "result_evaluation.jl", "run_zengkeran.jl")
                            path = joinpath(CODE_DIR, filename)
                            @test isfile(path)
                            parsed = Meta.parseall(read(path, String))
                            @test !contains_parse_failure(parsed)
                        end
                    end

                    @testset "config.jl fixed group parameters" begin
                        cfg = Base.include(Module(:ZengConfigProbe), joinpath(CODE_DIR, "config.jl"))
                        @test cfg.Fs == 1000
                        @test cfg.duration == 1
                        @test cfg.f0 == 50
                        @test cfg.A == 1
                        @test cfg.noiseAmp == 0.4
                        @test cfg.seed == 2026
                        @test cfg.filterOrder == 4
                        @test cfg.cutoffFreq == 80
                    end

                    original = TyBase.load(input_path; toworkspace=false)
                    @testset "Original shared input is unchanged" begin
                        @test initial_sha == FIXTURE_SHA256
                        @test as_scalar(original["Fs"]) == 1000
                        @test as_scalar(original["N"]) == 1000
                        @test length(original["noisySignal"]) == 1000
                    end

                    # Import only the two functional modules. The main entry
                    # remains reserved for the independent end-to-end run.
                    Base.include(@__MODULE__, joinpath(CODE_DIR, "filter_processing.jl"))
                    filtered = source_call(:filter_processing, PACKAGE_ROOT)
                    @testset "filter_processing.jl physical and independent numerical checks" begin
                        fs = Float64(as_scalar(filtered["Fs"]))
                        b, a = as_vector(filtered["b"]), as_vector(filtered["a"])
                        x = as_vector(original["cleanSignal"])
                        noisy = as_vector(original["noisySignal"])
                        causal = as_vector(filtered["filteredCausal"])
                        offline = as_vector(filtered["filteredZeroPhase"])
                        @test length(b) == length(a) == 5
                        @test length(causal) == length(offline) == length(x) == 1000
                        @test all(isfinite, causal)
                        @test all(isfinite, offline)
                        @test as_vector(filtered["noisySignal"]) == noisy
                        @test as_vector(filtered["cleanSignal"]) == x
                        @test maximum(abs.(TyMath.roots(a))) < 1
                        @test isapprox(as_scalar(filtered["mainMaxPoleRadius"]), maximum(abs.(TyMath.roots(a))); atol=1e-12, rtol=1e-12)

                        for f in (50.0, 80.0, 100.0)
                            measured_response = abs(source_call(:zeng_response, b, a, f, fs))
                            expected_response = analytic_butterworth_magnitude(f, 4, 80.0, fs)
                            @test isapprox(measured_response, expected_response; rtol=1e-9, atol=1e-11)
                        end
                        @test isapprox(abs(source_call(:zeng_response, b, a, 80.0, fs)), inv(sqrt(2)); atol=1e-10)
                        independent_causal = reference_causal_filter(b, a, noisy)
                        @test isapprox(causal, independent_causal; rtol=1e-9, atol=1e-10)

                        main = Matrix{Float64}(filtered["mainMetrics"])
                        baseline = Matrix{Float64}(filtered["baselineMetrics"])
                        sweep = Matrix{Float64}(filtered["parameterMetrics"])
                        @test size(main) == (4, 20)
                        @test size(baseline) == (2, 20)
                        @test size(sweep) == (48, 20)
                        @test all(isfinite, main)
                        @test all(isfinite, sweep)
                        @test all(sweep[:, 15] .== 1)
                        @test Set(sweep[:, 1]) == Set([2.0, 4.0, 6.0])
                        @test Set(sweep[:, 2]) == Set([60.0, 80.0, 100.0, 120.0])
                        @test count(==(2.0), sweep[:, 3]) == 24
                        @test count(==(1.0), sweep[:, 4]) == 24
                        for order in (2.0, 4.0, 6.0), cutoff in (60.0, 80.0, 100.0, 120.0)
                            @test count((sweep[:, 1] .== order) .& (sweep[:, 2] .== cutoff)) == 4
                        end
                        @test isapprox(main[3, 11], analytic_butterworth_magnitude(50.0, 4, 80.0, fs)^2; atol=1e-10)

                        # Recompute the main trimmed metrics independently.
                        idx = 51:950
                        independent_mse = mean(abs2, offline[idx] - x[idx])
                        independent_snr = 10 * log10(mean(abs2, x[idx]) / independent_mse)
                        @test isapprox(main[4, 6], independent_mse; rtol=1e-10, atol=1e-12)
                        @test isapprox(main[4, 7], independent_snr; atol=1e-9)
                        @test main[4, 6] < baseline[2, 6]
                        @test main[4, 16] < baseline[2, 16]
                    end

                    @testset "FFT odd even DC Nyquist and Parseval calibration" begin
                        _, odd_amp = source_call(:zeng_spectrum, cos.(2pi * 4 .* (0:8) ./ 9), 1000.0)
                        _, even_amp = source_call(:zeng_spectrum, cos.(pi .* (0:7)), 1000.0)
                        _, dc_amp = source_call(:zeng_spectrum, fill(2.0, 9), 1000.0)
                        @test isapprox(odd_amp[end], 1.0; atol=1e-11)
                        @test isapprox(even_amp[end], 1.0; atol=1e-11)
                        @test isapprox(dc_amp[1], 2.0; atol=1e-11)
                        @test maximum(abs.(dc_amp[2:end])) < 1e-11
                        fixture_noise = as_vector(original["noisySignal"]) - as_vector(original["cleanSignal"])
                        transform = TyMath.ty_fft(fixture_noise)
                        spectral_power = sum(abs2, transform) / length(fixture_noise)^2
                        @test isapprox(spectral_power, mean(abs2, fixture_noise); rtol=1e-11, atol=1e-12)
                        calibration_t = (0:999) ./ 1000.0
                        calibration = cos.(2pi * 150 .* calibration_t)
                        @test isapprox(source_call(:zeng_hf_power, calibration, 1000.0, 100.0), 0.5; atol=1e-11)
                        @test source_call(:zeng_hf_power, calibration, 1000.0, 200.0) < 1e-20
                    end

                    Base.include(@__MODULE__, joinpath(CODE_DIR, "result_evaluation.jl"))
                    evaluated = source_call(:result_evaluation, PACKAGE_ROOT)
                    @testset "result_evaluation.jl CSV MAT and expected outputs" begin
                        @test size(evaluated["allMainMetrics"]) == (6, 20)
                        @test size(evaluated["parameterMetrics"]) == (48, 20)
                        expected_columns = String.(vec(filtered["metricColumns"]))
                        for (name, expected_rows, expected_values) in (
                            ("main_metrics.csv", 6, evaluated["allMainMetrics"]),
                            ("parameter_comparison.csv", 48, evaluated["parameterMetrics"]))
                            header, csv_values = read_numeric_csv(joinpath(PACKAGE_ROOT, "report", name))
                            @test length(header) == 20
                            @test header == expected_columns
                            @test size(csv_values) == (expected_rows, 20)
                            @test isapprox(csv_values, expected_values; rtol=1e-10, atol=1e-10)
                        end
                        for name in ("filter_time_comparison.png", "filter_spectrum_comparison.png",
                                     "filter_frequency_response.png", "filter_phase_distortion.png",
                                     "filter_parameter_comparison.png")
                            path = joinpath(PACKAGE_ROOT, "figures", "filter", name)
                            @test isfile(path)
                            @test filesize(path) > 1000
                        end
                        for name in ("filter_results.mat", "evaluation_results.mat")
                            @test isfile(joinpath(PACKAGE_ROOT, "data", name))
                        end
                        @test isfile(joinpath(PACKAGE_ROOT, "report", "evaluation_summary.txt"))
                        @test isfile(joinpath(PACKAGE_ROOT, "report", "mworks_checks.txt"))

                        roundtrip_path = joinpath(test_dir, "mat_roundtrip.mat")
                        sample_metrics = Matrix{Float64}(filtered["mainMetrics"])
                        sample_signal = as_vector(filtered["filteredZeroPhase"])
                        sample_columns = expected_columns
                        TyBase.save(roundtrip_path, "-mat"; sample_metrics=sample_metrics,
                                    sample_signal=sample_signal, sample_columns=sample_columns, sample_fs=1000.0)
                        roundtrip = TyBase.load(roundtrip_path; toworkspace=false)
                        @test size(roundtrip["sample_metrics"]) == size(sample_metrics)
                        @test roundtrip["sample_metrics"] == sample_metrics
                        @test as_vector(roundtrip["sample_signal"]) == sample_signal
                        @test String.(vec(roundtrip["sample_columns"])) == sample_columns
                        @test as_scalar(roundtrip["sample_fs"]) == 1000.0
                    end

                    @testset "No persistent directory or input changes" begin
                        @test pwd() == previous_pwd
                        @test file_sha256(input_path) == initial_sha == FIXTURE_SHA256
                    end
                end
                println("PASS script-level tests completed. Entry-point end-to-end execution remains a separate step.")
            end
        end
    catch err
        open(log_path, "a") do log
            println(log, "FAIL script-level acceptance")
            showerror(log, err, catch_backtrace())
            println(log)
        end
        println(read(log_path, String))
        rethrow()
    end
    println(read(log_path, String))
    return log_path
end

run_script_tests()

end # module
