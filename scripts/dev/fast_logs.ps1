param(
	# The worktree whose test-logs folder should live on the fast drive (default: this one).
	[string]$Worktree = "",
	# Where the logs go (default: %LOCALAPPDATA%\ngg-test-logs\<worktree name>).
	[string]$Target = "",
	[switch]$Check
)

# Godot syncs every printed line to disk. On this machine D: is a spinning disk (about 85 ms a
# synced write) and C: an NVMe SSD (about 4 ms), so a run's log written under D: made each print
# cost 50-200 ms (docs/sprint/briefs/PERF1_slow_days.md). This turns a worktree's test-logs folder
# (gitignored) into a junction to a folder on the fast drive: every script and doc keeps its paths,
# and the writes land on the SSD. Existing logs are moved across. Run it when nothing is writing to
# the folder (no gate, run or batch in that worktree).
#   .\scripts\dev\fast_logs.ps1                      # this worktree
#   .\scripts\dev\fast_logs.ps1 -Worktree ..\ngg-s-x  # another one
#   .\scripts\dev\fast_logs.ps1 -Check               # say where test-logs points

$ErrorActionPreference = "Stop"
if ($Worktree -eq "") { $Worktree = (Resolve-Path (Join-Path $PSScriptRoot "..\..")).Path }
$Worktree = (Resolve-Path $Worktree).Path
$Logs = Join-Path $Worktree "test-logs"
if ($Target -eq "") { $Target = Join-Path $env:LOCALAPPDATA ("ngg-test-logs\" + (Split-Path -Leaf $Worktree)) }

$Item = Get-Item -LiteralPath $Logs -Force -ErrorAction SilentlyContinue
$IsJunction = $null -ne $Item -and ($Item.Attributes -band [IO.FileAttributes]::ReparsePoint)
if ($Check) {
	if ($IsJunction) { Write-Host "test-logs -> $($Item.Target)" } elseif ($null -ne $Item) { Write-Host "test-logs is a plain folder on $(Split-Path -Qualifier $Logs)" } else { Write-Host "no test-logs yet" }
	exit 0
}
if ($IsJunction) { Write-Host "already a junction: test-logs -> $($Item.Target)"; exit 0 }

New-Item -ItemType Directory -Force $Target | Out-Null
if ($null -ne $Item) {
	# Move the existing logs across, then replace the folder with the junction.
	Get-ChildItem -LiteralPath $Logs -Force | Move-Item -Destination $Target -Force
	Remove-Item -LiteralPath $Logs -Force -Recurse
}
New-Item -ItemType Junction -Path $Logs -Target $Target | Out-Null
Write-Host "test-logs -> $Target"
