function evaluation = result_evaluation(projectRoot)
% 曾科然 统一评价与参数实验汇总  MWORKS Syslab M语言
if nargin < 1
    projectRoot=fileparts(fileparts(mfilename('fullpath')));
end
F=load(fullfile(projectRoot,'data','filter_results.mat'));
reportDir=fullfile(projectRoot,'report');
figureDir=fullfile(projectRoot,'figures','filter');
if ~exist(reportDir,'dir'), mkdir(reportDir); end
if ~exist(figureDir,'dir'), mkdir(figureDir); end
metricColumns=F.metricColumns;
allMainMetrics=[F.baselineMetrics;F.mainMetrics];
parameterMetrics=F.parameterMetrics;
zeng_write_csv(fullfile(reportDir,'main_metrics.csv'),metricColumns,allMainMetrics);
zeng_write_csv(fullfile(reportDir,'parameter_comparison.csv'),metricColumns,parameterMetrics);

orders=F.orders; cutoffs=F.cutoffs;
offlineSnr=zeros(length(orders),length(cutoffs));
offlineGain=zeros(length(orders),length(cutoffs));
offlineMse=zeros(length(orders),length(cutoffs));
causalSnr=zeros(length(orders),length(cutoffs));
for oi=1:length(orders)
    for ci=1:length(cutoffs)
        sel=parameterMetrics(:,1)==orders(oi) & parameterMetrics(:,2)==cutoffs(ci) & parameterMetrics(:,3)==2 & parameterMetrics(:,4)==1;
        r=parameterMetrics(sel,:);
        offlineSnr(oi,ci)=r(1,7); offlineGain(oi,ci)=r(1,9); offlineMse(oi,ci)=r(1,6);
        sel=parameterMetrics(:,1)==orders(oi) & parameterMetrics(:,2)==cutoffs(ci) & parameterMetrics(:,3)==1 & parameterMetrics(:,4)==1;
        r=parameterMetrics(sel,:); causalSnr(oi,ci)=r(1,7);
    end
end
figParam=figure('Name','Zeng Keran Parameter Comparison','Position',[140 140 1100 820]);
subplot(2,2,1); plot(cutoffs,offlineSnr(1,:),'-o','LineWidth',1.1); hold on;
plot(cutoffs,offlineSnr(2,:),'-s','LineWidth',1.1); plot(cutoffs,offlineSnr(3,:),'-^','LineWidth',1.1);
grid on; title('Offline SNR after excluding both edges'); xlabel('Prototype cutoff / Hz'); ylabel('Reconstruction SNR / dB'); legend('Order 2','Order 4','Order 6');
subplot(2,2,2); plot(cutoffs,offlineGain(1,:),'-o','LineWidth',1.1); hold on;
plot(cutoffs,offlineGain(2,:),'-s','LineWidth',1.1); plot(cutoffs,offlineGain(3,:),'-^','LineWidth',1.1);
grid on; title('Measured 50 Hz amplitude retention'); xlabel('Prototype cutoff / Hz'); ylabel('Output amplitude / clean amplitude'); legend('Order 2','Order 4','Order 6');
subplot(2,2,3); plot(cutoffs,offlineMse(1,:),'-o','LineWidth',1.1); hold on;
plot(cutoffs,offlineMse(2,:),'-s','LineWidth',1.1); plot(cutoffs,offlineMse(3,:),'-^','LineWidth',1.1);
grid on; title('Offline MSE after excluding both edges'); xlabel('Prototype cutoff / Hz'); ylabel('MSE'); legend('Order 2','Order 4','Order 6');
subplot(2,2,4); plot(cutoffs,causalSnr(1,:),'-o','LineWidth',1.1); hold on;
plot(cutoffs,causalSnr(2,:),'-s','LineWidth',1.1); plot(cutoffs,causalSnr(3,:),'-^','LineWidth',1.1);
grid on; title('Causal SNR includes uncompensated phase delay'); xlabel('Prototype cutoff / Hz'); ylabel('Reconstruction SNR / dB'); legend('Order 2','Order 4','Order 6');
saveas(figParam,fullfile(figureDir,'filter_parameter_comparison.png'));

% 排名只对本条给定记录成立，不将观察到的最优值替换小组主参数。
sel=parameterMetrics(:,3)==2 & parameterMetrics(:,4)==1;
offlineTrimMetrics=parameterMetrics(sel,:);
[bestSnr,bestIndex]=max(offlineTrimMetrics(:,7));
bestRow=offlineTrimMetrics(bestIndex,:);
summaryId=fopen(fullfile(reportDir,'evaluation_summary.txt'),'w');
assert(summaryId>=0,'Cannot create evaluation summary');
fprintf(summaryId,'Zeng Keran digital filtering evaluation\n');
fprintf(summaryId,'MWORKS Syslab M-language, shared data/signal_data.mat, no noise regeneration.\n');
fprintf(summaryId,'Main design: Butterworth prototype order %d, cutoff %.0f Hz.\n',F.mainOrder,F.mainCutoff);
fprintf(summaryId,'mode: 0=input, 1=causal filter, 2=offline forward-backward filtfilt.\n');
fprintf(summaryId,'segment: 0=full length, 1=exclude %.3f s at both ends.\n',F.trimSeconds);
fprintf(summaryId,'SNR uses output-clean reconstruction error and includes amplitude/phase distortion.\n');
fprintf(summaryId,'No time alignment or gain compensation is applied.\n');
fprintf(summaryId,'Offline processing uses the whole record and has squared magnitude response with doubled effective order.\n\n');
for ri=1:size(allMainMetrics,1)
    r=allMainMetrics(ri,:);
    fprintf(summaryId,'mode=%d segment=%d samples=%d MSE=%.10g SNR=%.6f dB gain=%.6f phase=%.6f degree HF_noise_power=%.10g\n', ...
        r(3),r(4),r(5),r(6),r(7),r(9),r(10),r(16));
end
fprintf(summaryId,'\nHighest observed offline trimmed SNR among 12 designs: order %d cutoff %.0f Hz, SNR %.6f dB.\n',bestRow(1),bestRow(2),bestSnr);
fprintf(summaryId,'This is an exploratory result on one fixed noise record, not a general optimum.\n');
fprintf(summaryId,'Lower cutoff reduces noise but can attenuate 50 Hz; higher order sharpens transition and changes causal phase.\n');
fprintf(summaryId,'Trimming reduces edge influence but does not eliminate every possible boundary or phase effect.\n');
fprintf(summaryId,'HF_noise_power sums FFT power above %.0f Hz of filtered(noisy)-filtered(clean), using two-sided Parseval normalization.\n',F.highFreqThreshold);
fprintf(summaryId,'clean_distortion_MSE measures filtered(clean)-clean separately from the remaining noise.\n');
fprintf(summaryId,'Columns theory_gain_f0 and theory_phase_deg are steady-state predictions; measured values use sine/cosine/DC fitting.\n');
fclose(summaryId);
save(fullfile(projectRoot,'data','evaluation_results.mat'),'metricColumns','allMainMetrics','parameterMetrics', ...
    'orders','cutoffs','offlineSnr','offlineGain','offlineMse','causalSnr','bestRow');
evaluation=load(fullfile(projectRoot,'data','evaluation_results.mat'));
fprintf('Evaluation complete: report/main_metrics.csv and report/parameter_comparison.csv\n');
end

function zeng_write_csv(filename,columns,values)
fid=fopen(filename,'w'); assert(fid>=0,'Cannot open CSV');
for ci=1:length(columns)
    if ci>1, fprintf(fid,','); end
    fprintf(fid,'%s',columns{ci});
end
fprintf(fid,'\n');
for ri=1:size(values,1)
    for ci=1:size(values,2)
        if ci>1, fprintf(fid,','); end
        fprintf(fid,'%.12g',values(ri,ci));
    end
    fprintf(fid,'\n');
end
fclose(fid);
end
