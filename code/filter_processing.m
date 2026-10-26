function filterResults = filter_processing(projectRoot)
% 曾科然 数字滤波模块  MWORKS Syslab M语言
% 直接读取小组数据。filter 为因果处理；filtfilt 为离线双向处理。
% filtfilt 的稳态幅频响应为 |H|^2，等效阶数加倍，不能用于实时处理。
if nargin < 1
    projectRoot = fileparts(fileparts(mfilename('fullpath')));
end
run(fullfile(projectRoot, 'code', 'config.m'));
configuredFs = Fs;
configuredF0 = f0;
mainOrder = filterOrder;
mainCutoff = cutoffFreq;
inputFile = fullfile(projectRoot, 'data', 'signal_data.mat');
assert(exist(inputFile, 'file') == 2, 'Missing data/signal_data.mat');
S = load(inputFile);
Fs = S.Fs;
f0 = S.f0;
t = S.t(:)';
cleanSignal = S.cleanSignal(:)';
noisySignal = S.noisySignal(:)';
N = length(t);
noise = noisySignal - cleanSignal;
assert(Fs == configuredFs && f0 == configuredF0, 'config and data parameters disagree');
assert(N == S.N && length(cleanSignal) == N && length(noisySignal) == N, 'Invalid vector lengths');
assert(all(isfinite(cleanSignal)) && all(isfinite(noisySignal)), 'Nonfinite input');
assert(max(abs(diff(t) - 1/Fs)) < 1e-10, 'Time axis does not match Fs');
assert(mainCutoff > f0 && mainCutoff < Fs/2, 'Invalid cutoff frequency');
if isfield(S, 'noise')
    assert(max(abs(noise - S.noise(:)')) < 1e-10, 'Input signal does not equal clean plus noise');
end
trimSeconds = 0.05;
trimSamples = round(trimSeconds * Fs);
assert(N > 2*trimSamples + 10, 'Record too short for edge exclusion');
trimIndices = (trimSamples+1):(N-trimSamples);
highFreqThreshold = 100;
assert(highFreqThreshold < Fs/2, 'High frequency threshold must be below Nyquist');
dataDir = fullfile(projectRoot, 'data');
figureDir = fullfile(projectRoot, 'figures', 'filter');
reportDir = fullfile(projectRoot, 'report');
if ~exist(figureDir, 'dir'), mkdir(figureDir); end
if ~exist(reportDir, 'dir'), mkdir(reportDir); end

% 20 个固定数值列。mode: 0=input, 1=causal, 2=offline zero phase。
% segment: 0=full record, 1=exclude 0.05 s at both ends。
metricColumns = {'order','cutoff_Hz','mode','segment','N_eval', ...
    'MSE','SNR_dB','SNR_gain_dB','measured_gain_f0','measured_phase_deg', ...
    'theory_gain_f0','theory_gain_dB','theory_phase_deg','max_pole_radius','stable', ...
    'HF_noise_power','noise_power','clean_distortion_MSE','HF_error_power','error_power'};
baselineMetrics = zeros(2,20);
for segment = 0:1
    if segment == 0, idx = 1:N; else, idx = trimIndices; end
    baselineMetrics(segment+1,:) = zeng_metrics(0,0,0,segment,Fs,f0,t(idx), ...
        cleanSignal(idx),noisySignal(idx),noisySignal(idx),cleanSignal(idx),1,0,highFreqThreshold);
end
if isfield(S, 'snrBefore')
    assert(abs(baselineMetrics(1,7)-S.snrBefore) < 1e-6, 'Stored SNR does not match input data');
end

[b,a] = butter(mainOrder, mainCutoff/(Fs/2));
filteredCausal = filter(b,a,noisySignal);
filteredZeroPhase = filtfilt(b,a,noisySignal);
cleanCausal = filter(b,a,cleanSignal);
cleanZeroPhase = filtfilt(b,a,cleanSignal);
noiseCausal = filteredCausal-cleanCausal;
noiseZeroPhase = filteredZeroPhase-cleanZeroPhase;
mainPoles = roots(a);
mainMaxPoleRadius = max(abs(mainPoles));
assert(mainMaxPoleRadius < 1, 'Main filter is unstable');
assert(all(isfinite(filteredCausal)) && all(isfinite(filteredZeroPhase)), 'Nonfinite filter output');
mainHf0 = zeng_response(b,a,f0,Fs);
mainMetrics = zeros(4,20);
for mode = 1:2
    if mode == 1
        y = filteredCausal; yc = cleanCausal; h0 = mainHf0;
    else
        y = filteredZeroPhase; yc = cleanZeroPhase; h0 = abs(mainHf0)^2;
    end
    for segment = 0:1
        if segment == 0, idx = 1:N; else, idx = trimIndices; end
        row = (mode-1)*2 + segment+1;
        mainMetrics(row,:) = zeng_metrics(mainOrder,mainCutoff,mode,segment,Fs,f0,t(idx), ...
            cleanSignal(idx),noisySignal(idx),y(idx),yc(idx),h0,mainMaxPoleRadius,highFreqThreshold);
    end
end

% 同一条噪声记录上比较 12 组参数，2 种处理，2 个评价区间。
orders = [2 4 6];
cutoffs = [60 80 100 120];
parameterMetrics = zeros(length(orders)*length(cutoffs)*4,20);
row = 0;
for oi = 1:length(orders)
    for ci = 1:length(cutoffs)
        order = orders(oi); cutoff = cutoffs(ci);
        assert(cutoff < Fs/2, 'Sweep cutoff must be below Nyquist');
        [bs,as] = butter(order,cutoff/(Fs/2));
        poleRadius = max(abs(roots(as)));
        assert(poleRadius < 1, 'Unstable filter in parameter sweep');
        hs = zeng_response(bs,as,f0,Fs);
        for mode = 1:2
            if mode == 1
                y = filter(bs,as,noisySignal); yc = filter(bs,as,cleanSignal); h0 = hs;
            else
                y = filtfilt(bs,as,noisySignal); yc = filtfilt(bs,as,cleanSignal); h0 = abs(hs)^2;
            end
            assert(all(isfinite(y)), 'Nonfinite sweep output');
            for segment = 0:1
                if segment == 0, idx = 1:N; else, idx = trimIndices; end
                row = row+1;
                parameterMetrics(row,:) = zeng_metrics(order,cutoff,mode,segment,Fs,f0,t(idx), ...
                    cleanSignal(idx),noisySignal(idx),y(idx),yc(idx),h0,poleRadius,highFreqThreshold);
            end
        end
    end
end

[freqAxisSingle,cleanAmpSingle] = zeng_spectrum(cleanSignal,Fs);
[unused,noisyAmpSingle] = zeng_spectrum(noisySignal,Fs);
[unused,causalAmpSingle] = zeng_spectrum(filteredCausal,Fs);
[unused,zeroPhaseAmpSingle] = zeng_spectrum(filteredZeroPhase,Fs);
[responseH,responseW] = freqz(b,a,2048);
responseFrequency = responseW*Fs/(2*pi);
responseSingleDB = 20*log10(max(abs(responseH),1e-12));
responseDoubleDB = 40*log10(max(abs(responseH),1e-12));
responsePhaseDegrees = unwrap(angle(responseH))*180/pi;

figTime = figure('Name','Zeng Keran Time Comparison','Position',[60 60 1100 820]);
subplot(3,1,1); plot(t,noisySignal,'Color',[0.65 0.65 0.65]); hold on;
plot(t,cleanSignal,'k','LineWidth',1.2); grid on; xlim([0 0.2]);
title('Input: original and noisy signal'); xlabel('Time / s'); ylabel('Amplitude'); legend('Noisy','Clean');
subplot(3,1,2); plot(t,filteredCausal,'b','LineWidth',1.1); hold on;
plot(t,cleanSignal,'k--'); grid on; xlim([0 0.2]);
title('Causal filter: phase delay is retained'); xlabel('Time / s'); ylabel('Amplitude'); legend('Causal','Clean');
subplot(3,1,3); plot(t,filteredZeroPhase,'r','LineWidth',1.1); hold on;
plot(t,cleanSignal,'k--'); grid on; xlim([0 0.2]);
title('Offline filtfilt: zero phase, squared magnitude response'); xlabel('Time / s'); ylabel('Amplitude'); legend('Offline','Clean');
saveas(figTime,fullfile(figureDir,'filter_time_comparison.png'));

figSpectrum = figure('Name','Zeng Keran Spectrum Comparison','Position',[80 80 1100 760]);
subplot(2,1,1); plot(freqAxisSingle,noisyAmpSingle,'Color',[0.65 0.65 0.65]); hold on;
plot(freqAxisSingle,causalAmpSingle,'b'); plot(freqAxisSingle,zeroPhaseAmpSingle,'r');
plot(freqAxisSingle,cleanAmpSingle,'k--'); grid on; xlim([0 150]);
title('Single-sided amplitude spectrum'); xlabel('Frequency / Hz'); ylabel('Amplitude'); legend('Noisy','Causal','Offline','Clean');
subplot(2,1,2); plot(freqAxisSingle,20*log10(max(noisyAmpSingle,1e-10)),'Color',[0.65 0.65 0.65]); hold on;
plot(freqAxisSingle,20*log10(max(causalAmpSingle,1e-10)),'b');
plot(freqAxisSingle,20*log10(max(zeroPhaseAmpSingle,1e-10)),'r');
grid on; xlim([0 Fs/2]); ylim([-100 5]);
title('Spectrum over full Nyquist band'); xlabel('Frequency / Hz'); ylabel('Amplitude / dB'); legend('Noisy','Causal','Offline');
saveas(figSpectrum,fullfile(figureDir,'filter_spectrum_comparison.png'));

figResponse = figure('Name','Zeng Keran Filter Response','Position',[100 100 1100 760]);
subplot(2,1,1); plot(responseFrequency,responseSingleDB,'b','LineWidth',1.1); hold on;
plot(responseFrequency,responseDoubleDB,'r','LineWidth',1.1); grid on; xlim([0 250]); ylim([-100 5]);
title(sprintf('Butterworth prototype: order %d, cutoff %.0f Hz',mainOrder,mainCutoff));
xlabel('Frequency / Hz'); ylabel('Gain / dB'); legend('Single pass H','Offline |H|^2');
subplot(2,1,2); plot(responseFrequency,responsePhaseDegrees,'b'); hold on;
plot(responseFrequency,zeros(size(responseFrequency)),'r--'); grid on; xlim([0 250]);
title('Steady-state phase response'); xlabel('Frequency / Hz'); ylabel('Phase / degree'); legend('Causal','Offline zero phase');
saveas(figResponse,fullfile(figureDir,'filter_frequency_response.png'));

figPhase = figure('Name','Zeng Keran Phase and Distortion','Position',[120 120 1100 760]);
subplot(2,1,1); plot(t,cleanSignal,'k','LineWidth',1.2); hold on;
plot(t,cleanCausal,'b'); plot(t,cleanZeroPhase,'r--'); grid on; xlim([0.1 0.2]);
title('Filtering the clean component isolates amplitude and phase distortion');
xlabel('Time / s'); ylabel('Amplitude'); legend('Clean input','Causal clean output','Offline clean output');
subplot(2,1,2); plot(t,filteredCausal-cleanSignal,'b'); hold on;
plot(t,filteredZeroPhase-cleanSignal,'r'); grid on; xlim([0 0.2]);
title('Reconstruction error includes remaining noise and signal distortion');
xlabel('Time / s'); ylabel('Output minus clean'); legend('Causal error','Offline error');
saveas(figPhase,fullfile(figureDir,'filter_phase_distortion.png'));

% 独立物理检查：奇数长度最高正频点、偶数长度 Nyquist 幅值应为 1。
[fTest,aTest] = zeng_spectrum(cos(2*pi*4*(0:8)/9),Fs);
assert(abs(aTest(end)-1) < 1e-10, 'Odd length spectrum scaling failed');
[fTest,aTest] = zeng_spectrum(cos(pi*(0:7)),Fs);
assert(abs(aTest(end)-1) < 1e-10, 'Nyquist scaling failed');
assert(mainMetrics(4,6) < baselineMetrics(2,6), 'Main offline filter did not reduce trimmed MSE');
assert(length(filteredCausal)==N && length(filteredZeroPhase)==N, 'Output length changed');
assert(all(parameterMetrics(:,15)==1), 'Pole stability check failed');

% 通过所有验收后才保存数值结果；入口的 run_status.txt 记录整次运行状态。
save(fullfile(dataDir,'filter_results.mat'),'Fs','f0','N','t','cleanSignal','noisySignal','noise', ...
    'mainOrder','mainCutoff','b','a','mainPoles','mainMaxPoleRadius','mainHf0', ...
    'filteredCausal','filteredZeroPhase','cleanCausal','cleanZeroPhase','noiseCausal','noiseZeroPhase', ...
    'trimSeconds','trimSamples','trimIndices','highFreqThreshold','metricColumns', ...
    'baselineMetrics','mainMetrics','orders','cutoffs','parameterMetrics', ...
    'freqAxisSingle','cleanAmpSingle','noisyAmpSingle','causalAmpSingle','zeroPhaseAmpSingle', ...
    'responseFrequency','responseSingleDB','responseDoubleDB','responsePhaseDegrees');

logId = fopen(fullfile(reportDir,'mworks_checks.txt'),'w');
assert(logId >= 0,'Cannot create check log');
fprintf(logId,'MWORKS Syslab M-language digital filter checks\n');
fprintf(logId,'Input: %s\n',inputFile);
fprintf(logId,'PASS same stored noisy signal used; noise was not regenerated\n');
fprintf(logId,'PASS Fs=%.0f Hz; f0=%.0f Hz; N=%d; input/config agreement\n',Fs,f0,N);
fprintf(logId,'PASS finite outputs, equal length, stable poles for all 12 parameter designs\n');
fprintf(logId,'PASS odd N and even Nyquist single-sided amplitude calibration\n');
fprintf(logId,'PASS offline trimmed MSE is below input trimmed MSE\n');
fprintf(logId,'Main filter: prototype order=%d, cutoff=%.0f Hz, max pole radius=%.12f\n',mainOrder,mainCutoff,mainMaxPoleRadius);
fprintf(logId,'Offline filtfilt is noncausal, has |H|^2 response and doubled effective order.\n');
fprintf(logId,'No delay alignment, amplitude correction, or parameter retuning is applied to reported SNR/MSE.\n');
fprintf(logId,'SNR=10*log10(mean(clean^2)/mean((output-clean)^2)); includes signal distortion.\n');
fprintf(logId,'Trimmed evaluation excludes %d samples (%.3f s) at each end for every method.\n',trimSamples,trimSeconds);
fprintf(logId,'HF_noise_power is two-sided Parseval power above %.0f Hz of output-filter(clean).\n',highFreqThreshold);
fprintf(logId,'Measured f0 gain/phase use least-squares sine/cosine/DC fits; theoretical gain is separate.\n');
fprintf(logId,'Input SNR full=%.9f dB; offline SNR full=%.9f dB; offline SNR trimmed=%.9f dB\n', ...
    baselineMetrics(1,7),mainMetrics(3,7),mainMetrics(4,7));
fclose(logId);
fprintf('Digital filtering complete. Saved %s\n',fullfile(dataDir,'filter_results.mat'));
fprintf('Input SNR %.4f dB; offline full %.4f dB; offline trimmed %.4f dB\n',baselineMetrics(1,7),mainMetrics(3,7),mainMetrics(4,7));
filterResults = load(fullfile(dataDir,'filter_results.mat'));
end

function h = zeng_response(b,a,f,Fs)
w = 2*pi*f/Fs;
h = sum(b(:)'.*exp(-1i*w*(0:length(b)-1))) / sum(a(:)'.*exp(-1i*w*(0:length(a)-1)));
end

function row = zeng_metrics(order,cutoff,mode,segment,Fs,f0,t,x,input,y,yClean,h0,poleRadius,hf)
x=x(:); input=input(:); y=y(:); yClean=yClean(:); t=t(:);
L=length(x); error=y-x; inputError=input-x; outputNoise=y-yClean;
mse=mean(error.^2); baseMse=mean(inputError.^2); sp=mean(x.^2);
snr=10*log10(sp/max(mse,realmin)); baseSnr=10*log10(sp/max(baseMse,realmin));
basis=[sin(2*pi*f0*t),cos(2*pi*f0*t),ones(L,1)];
cx=basis\x; cy=basis\y;
gain=sqrt(cy(1)^2+cy(2)^2)/sqrt(cx(1)^2+cx(2)^2);
phase=angle(exp(1i*(atan2(cy(2),cy(1))-atan2(cx(2),cx(1)))))*180/pi;
hfNoise=zeng_hf_power(outputNoise,Fs,hf); hfError=zeng_hf_power(error,Fs,hf);
row=[order,cutoff,mode,segment,L,mse,snr,snr-baseSnr,gain,phase,abs(h0), ...
    20*log10(max(abs(h0),realmin)),angle(h0)*180/pi,poleRadius,double(poleRadius<1), ...
    hfNoise,mean(outputNoise.^2),mean((yClean-x).^2),hfError,mse];
end

function power = zeng_hf_power(x,Fs,threshold)
L=length(x); k=0:L-1; foldedFrequency=min(k,L-k)*Fs/L;
X=fft(x(:)'); mask=foldedFrequency>threshold;
power=sum(abs(X(mask)).^2)/(L^2);
end

function [frequency,amplitude] = zeng_spectrum(x,Fs)
L=length(x); X=fft(x(:)'); M=floor(L/2)+1;
amplitude=abs(X(1:M))/L;
if rem(L,2)==0
    if M>2, amplitude(2:M-1)=2*amplitude(2:M-1); end
else
    if M>1, amplitude(2:M)=2*amplitude(2:M); end
end
frequency=(0:M-1)*Fs/L;
end
