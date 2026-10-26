% 曾科然任务统一入口  在 MWORKS Syslab M语言编辑器中运行本文件。
% 本入口从自身路径定位项目；不重新生成输入噪声，不修改持久工作目录。
projectRoot=fileparts(fileparts(mfilename('fullpath')));
assert(~isempty(projectRoot),'Run this saved file in MWORKS Syslab');
reportDir=fullfile(projectRoot,'report');
if ~exist(reportDir,'dir'), mkdir(reportDir); end
statusFile=fullfile(reportDir,'run_status.txt');
inputFile=fullfile(projectRoot,'data','signal_data.mat');
startedAt=datestr(now);
statusId=fopen(statusFile,'w');
assert(statusId>=0,'Cannot initialize run status; calculation was not started');
fprintf(statusId,'INCOMPLETE\n');
fprintf(statusId,'Started at runtime local time: %s\n',startedAt);
fprintf(statusId,'Input: %s\n',inputFile);
fprintf(statusId,'This run has not passed. Existing results may be from an earlier run.\n');
fclose(statusId);
try
    addpath(fullfile(projectRoot,'code'));
    fprintf('Zeng Keran digital filter task in MWORKS Syslab\n');
    fprintf('Project: %s\n',projectRoot);
    filterResults=filter_processing(projectRoot);
    evaluation=result_evaluation(projectRoot);
    statusId=fopen(statusFile,'w');
    assert(statusId>=0,'Cannot save final run status');
    fprintf(statusId,'PASS\n');
    fprintf(statusId,'Started at runtime local time: %s\n',startedAt);
    fprintf(statusId,'Completed at runtime local time: %s\n',datestr(now));
    fprintf(statusId,'Input: %s\n',inputFile);
    fprintf(statusId,'Filtering checks and evaluation completed successfully in MWORKS Syslab.\n');
    fclose(statusId);
    fprintf('Completed: data/filter_results.mat, data/evaluation_results.mat\n');
    fprintf('Figures: figures/filter/  Metrics and checks: report/\n');
catch err
    statusId=fopen(statusFile,'w');
    if statusId>=0
        fprintf(statusId,'FAIL\n');
        fprintf(statusId,'Started at runtime local time: %s\n',startedAt);
        fprintf(statusId,'Failed at runtime local time: %s\n',datestr(now));
        fprintf(statusId,'Input: %s\n',inputFile);
        fprintf(statusId,'Error: %s\n',err.message);
        fprintf(statusId,'Do not treat existing result files as a passed run.\n');
        fclose(statusId);
    end
    rethrow(err);
end
