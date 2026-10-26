param(
    [string]$JuliaLauncher = '',
    [switch]$CheckOnly
)
$ErrorActionPreference = 'Stop'
$projectRoot = $PSScriptRoot
$iniPath = Join-Path $env:USERPROFILE '.syslab\syslab-env.ini'
if (-not $JuliaLauncher -and (Test-Path -LiteralPath $iniPath)) {
    $juliaLine = Get-Content -LiteralPath $iniPath | Where-Object { $_ -match '^\s*JULIA_HOME\s*=' } | Select-Object -First 1
    if ($juliaLine) {
        $juliaHome = ($juliaLine -replace '^\s*JULIA_HOME\s*=\s*', '').Trim().Trim('"')
        $JuliaLauncher = Join-Path $juliaHome 'bin\julia-ty.bat'
    }
}
if (-not $JuliaLauncher) {
    throw 'Cannot find the MWORKS runtime configuration. Pass -JuliaLauncher with the full path to the installed julia-ty.bat.'
}
if (-not (Test-Path -LiteralPath $JuliaLauncher -PathType Leaf)) { throw "MWORKS Julia launcher not found: $JuliaLauncher" }
$JuliaLauncher = (Get-Item -LiteralPath $JuliaLauncher).FullName
if ((Split-Path -Leaf $JuliaLauncher) -ne 'julia-ty.bat') { throw 'Use the MWORKS julia-ty.bat launcher.' }
$juliaBin = Split-Path -Parent $JuliaLauncher
$entryPath = Join-Path $projectRoot 'julia\code\run_zengkeran.jl'
if (-not (Test-Path -LiteralPath $entryPath -PathType Leaf)) { throw "Entry point not found: $entryPath" }
if (-not (Test-Path -LiteralPath (Join-Path $projectRoot 'data\signal_data.mat') -PathType Leaf)) { throw 'Missing data/signal_data.mat. Copy the shared input before running.' }
if ($CheckOnly) {
    Write-Output "Launcher: $JuliaLauncher"
    Write-Output "Entry: $entryPath"
    Write-Output 'Path check passed. Julia and package licences have not been tested by -CheckOnly.'
    return
}
$logDir = Join-Path $projectRoot 'verification'
New-Item -ItemType Directory -Force -Path $logDir | Out-Null
$logPath = Join-Path $logDir 'mworks_julia_latest.log'
$reportDir = Join-Path $projectRoot 'report'
New-Item -ItemType Directory -Force -Path $reportDir | Out-Null
$statusPath = Join-Path $reportDir 'run_status.txt'
Set-Content -LiteralPath $statusPath -Encoding utf8 -Value @('INCOMPLETE', 'MWORKS runtime launch has started. A previous PASS is not valid for this launch.')
$savedPath = $env:PATH
try {
    $env:PATH = $juliaBin + ';' + $savedPath
    & $JuliaLauncher $entryPath 2>&1 | Tee-Object -FilePath $logPath
    $runtimeExit = $LASTEXITCODE
    if ($runtimeExit -ne 0) { throw "MWORKS exited with code $runtimeExit. See $logPath" }
    if (-not (Test-Path -LiteralPath $statusPath)) { throw "No run status created. See $logPath" }
    $status = Get-Content -LiteralPath $statusPath -TotalCount 1
    if ($status -ne 'PASS') { throw "MWORKS task did not pass; status=$status. See $logPath" }
    Write-Output 'MWORKS Syslab native Julia filtering and evaluation completed. Review report/ and figures/filter/.'
} finally {
    $env:PATH = $savedPath
}
