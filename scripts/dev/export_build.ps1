[CmdletBinding()]
param(
	# Days the finished build plays by itself afterwards; 0 skips the check.
	[int]$Days = 360,
	[int]$TimeoutSec = 900,
	# The check plays off screen and muted, since the owner is using this PC; -Shown puts it on screen with sound.
	[switch]$Shown
)

# Exports the Windows release build to build/Hearthlines/ and has it play itself (scripts/self_check.gd): founds a
# town, plays, saves, loads, and pictures each screen into build/check/. Needs Godot's export templates of the same
# version in %APPDATA%\Godot\export_templates. Exits 1 if the export or the check fails.
#   .\scripts\dev\export_build.ps1

$ErrorActionPreference = "Stop"
. (Join-Path $PSScriptRoot "godot_common.ps1")
$Root = Get-NggProjectRoot
$Godot = Resolve-GodotBin $Root
if (-not $Godot) { Write-Host "ERROR: Godot not found (GODOT_BIN or .godot-exe)."; exit 3 }
$Build = Join-Path $Root "build\Hearthlines"
$Exe = Join-Path $Build "Hearthlines.exe"
$Check = Join-Path $Root "build\check"
New-Item -ItemType Directory -Force -Path $Build, $Check | Out-Null
# Godot must not import what a build contains.
if (-not (Test-Path (Join-Path $Root "build\.gdignore"))) { New-Item -ItemType File -Path (Join-Path $Root "build\.gdignore") | Out-Null }

if (-not (Wait-GodotSlot)) { Write-Host "ERROR: no Godot slot came free."; exit 124 }
$Started = Get-Date
$Log = Join-Path $Check "export.log"
$Process = Start-Process -FilePath $Godot -ArgumentList "--headless --path `"$Root`" --export-release Windows `"$Exe`"" -WorkingDirectory $Root -PassThru -NoNewWindow -RedirectStandardOutput $Log -RedirectStandardError "$Log.err"
$null = $Process.Handle
if (-not $Process.WaitForExit($TimeoutSec * 1000)) { Stop-ProcessTree $Process.Id; Write-Host "EXPORT timed out; log $Log"; exit 1 }
if ($Process.ExitCode -ne 0 -or -not (Test-Path $Exe) -or (Get-Item $Exe).LastWriteTime -lt $Started) {
	Write-Host "EXPORT FAILED (exit $($Process.ExitCode)); log $Log"
	Get-Content "$Log.err" -TotalCount 12
	exit 1
}
$Size = [math]::Round(((Get-ChildItem $Build -File | Measure-Object Length -Sum).Sum) / 1MB)
Write-Host "EXPORT ok: $Exe ($Size MB in all)"
if ($Days -le 0) { exit 0 }

$Report = Join-Path $Check "report.json"
if (Test-Path $Report) { Remove-Item $Report }
$Quiet = if ($Shown) { "" } else { "--audio-driver Dummy --position -8000,100 " }
$Run = Start-Process -FilePath $Exe -ArgumentList "$Quiet-- --self-check=`"$($Check -replace '\\', '/')`" --days=$Days" -WorkingDirectory $Build -PassThru
$null = $Run.Handle
if (-not $Run.WaitForExit($TimeoutSec * 1000)) { Stop-ProcessTree $Run.Id; Write-Host "CHECK timed out after $TimeoutSec s"; exit 1 }
if (-not (Test-Path $Report)) { Write-Host "CHECK FAILED: the build wrote no report (exit $($Run.ExitCode))"; exit 1 }
Get-Content $Report
if ($Run.ExitCode -ne 0) { Write-Host "CHECK FAILED"; exit 1 }
Write-Host "CHECK ok; pictures in $Check"
exit 0
