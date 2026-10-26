param([string]$SyslabRoot = 'D:\Syslab 2026b')
$ErrorActionPreference = 'Stop'
$projectRoot = $PSScriptRoot
$mlangPath = Join-Path $SyslabRoot 'Tools\TyMLangDist\mlang.bat'
$juliaBin = 'C:\Users\Public\TongYuan\julia-1.10.10\bin'
$iniPath = Join-Path $env:USERPROFILE '.syslab\syslab-env.ini'
if (Test-Path -LiteralPath $iniPath) {
    $juliaLine = Get-Content -LiteralPath $iniPath | Where-Object { $_ -match '^JULIA_HOME=' } | Select-Object -First 1
    if ($juliaLine) { $juliaBin = Join-Path ($juliaLine.Substring(11).Trim()) 'bin' }
}
if (-not (Test-Path -LiteralPath $mlangPath)) { throw "MWORKS MLang not found: $mlangPath. Use -SyslabRoot to select an installed MWORKS folder." }
if (-not (Test-Path -LiteralPath (Join-Path $juliaBin 'julia-ty.bat'))) { throw "MWORKS Julia runtime not found: $juliaBin" }
$logDir = Join-Path $projectRoot 'verification'
New-Item -ItemType Directory -Force -Path $logDir | Out-Null
$logPath = Join-Path $logDir 'mworks_cli_latest.log'
$entryPath = (Join-Path $projectRoot 'code\run_zengkeran.m').Replace('\','/').Replace("'","''")
$reportDir = Join-Path $projectRoot 'report'
New-Item -ItemType Directory -Force -Path $reportDir | Out-Null
$statusPath = Join-Path $reportDir 'run_status.txt'
Set-Content -LiteralPath $statusPath -Encoding utf8 -Value @('INCOMPLETE', 'MWORKS runtime launch has started. A previous PASS is not valid for this launch.')
$savedPath = $env:PATH
try {
    $env:PATH = $juliaBin + ';' + $savedPath
    & $mlangPath "run('$entryPath')" 2>&1 | Tee-Object -FilePath $logPath
    $runtimeExit = $LASTEXITCODE
    if ($runtimeExit -ne 0) { throw "MWORKS exited with code $runtimeExit. See $logPath" }
    if (-not (Test-Path -LiteralPath $statusPath)) { throw "No run status created. See $logPath" }
    $status = Get-Content -LiteralPath $statusPath -TotalCount 1
    if ($status -ne 'PASS') { throw "MWORKS task did not pass; status=$status. See $logPath" }
    Write-Output 'MWORKS filtering and evaluation completed. Review report/ and figures/filter/.'
} finally {
    $env:PATH = $savedPath
}
