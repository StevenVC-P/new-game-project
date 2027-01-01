param(
	# A SceneTree script: res://tests/x.gd or tests/x.gd.
	[Parameter(Mandatory = $true, Position = 0)][string]$Script,
	# Arguments for the script, passed after "--" (e.g. "--environments=forested --years=2").
	[string]$ScriptArgs = "",
	# Regex of log lines to show, e.g. '^\[DIV\] (SUM|INV)' or '\[BENCH\]'.
	[string]$Filter = "",
	[int]$MaxLines = 40,
	[int]$TimeoutSeconds = 1800,
	# A name for the log folder (test-logs/run/<time>-<label>/).
	[string]$Label = "",
	# Run another worktree (a fixed commit for a baseline); logs still go to this worktree.
	[string]$ProjectRoot = "",
	# Visual captures need a real window (tests/visual/*_capture.gd): drops --headless.
	[switch]$Windowed,
	# Windowed runs open off screen and muted, since the owner is using this PC; -Shown puts them on screen with sound.
	[switch]$Shown,
	[switch]$Json
)

# Runs one Godot script, waits for a slot under the owner's four-process limit, writes the whole
# log to a file (piping Godot's household log stalls it on Windows), and prints only a digest:
# exit code, time, errors and warnings with their script lines, lines matching -Filter, and the tail.
# Exits with Godot's exit code (124 on timeout, 3 when Godot can't be found, 4 when it exited 0 over script errors).
#   .\scripts\dev\godot_run.ps1 tests/home_ladder_validation.gd
#   .\scripts\dev\godot_run.ps1 tests/sim/divergence_check.gd -ScriptArgs "--environments=forested --starts=1 --years=1" -Filter '^\[DIV\] (SUM|INV|REPEAT)'

$ErrorActionPreference = "Stop"
. (Join-Path $PSScriptRoot "godot_common.ps1")
$Here = Get-NggProjectRoot
if ($ProjectRoot -eq "") { $ProjectRoot = $Here }
$ProjectRoot = (Resolve-Path $ProjectRoot).Path
$Godot = Resolve-GodotBin $Here
if (-not $Godot) {
	Write-Host "ERROR: Godot not found. Set GODOT_BIN, or put the executable's path in the main folder's .godot-exe."
	exit 3
}
$ResPath = $Script -replace '\\', '/'
if ($ResPath -notlike "res://*") { $ResPath = "res://" + $ResPath.TrimStart('./') }
if ($Label -eq "") { $Label = [IO.Path]::GetFileNameWithoutExtension($ResPath) }
$Stamp = Get-Date -Format "yyyyMMdd-HHmmss"
$LogDir = Join-Path $Here "test-logs/run/$Stamp-$Label"
# Runs started in the same second each get a folder of their own: creating one that exists fails without -Force.
$Try = 1
while (-not (New-Item -ItemType Directory -Path $LogDir -ErrorAction SilentlyContinue)) {
	$Try++
	if ($Try -gt 50) { Write-Host "ERROR: can't make a log folder at $LogDir"; exit 3 }
	$LogDir = Join-Path $Here "test-logs/run/$Stamp-$Try-$Label"
}
$Log = Join-Path $LogDir "godot.log"

$GodotArgs = @()
if (-not $Windowed) { $GodotArgs += "--headless" }
elseif (-not $Shown) { $GodotArgs += @("--audio-driver", "Dummy", "--position", "-8000,100") }
$GodotArgs += @("--path", "`"$ProjectRoot`"", "--script", $ResPath)
if ($ScriptArgs -ne "") { $GodotArgs += @("--", $ScriptArgs) }

if (-not (Wait-GodotSlot)) { Write-Host "ERROR: no Godot slot came free within an hour."; exit 124 }
$Timer = [Diagnostics.Stopwatch]::StartNew()
$Process = Start-Process -FilePath $Godot -ArgumentList ($GodotArgs -join " ") -WorkingDirectory $ProjectRoot -PassThru -NoNewWindow -RedirectStandardOutput $Log -RedirectStandardError "$Log.err"
$null = $Process.Handle  # without it, ExitCode reads as null after the process exits
$Finished = $Process.WaitForExit($TimeoutSeconds * 1000)
$Code = 124
if ($Finished) { $Code = $Process.ExitCode } else { Stop-ProcessTree $Process.Id }
# A script error ends the function it is in and nothing else, so a run can exit 0 over hundreds of them.
$ScriptErrors = $Finished -and $Code -eq 0 -and [bool](Select-String -LiteralPath "$Log.err" -Pattern "^SCRIPT ERROR" -Quiet)
if ($ScriptErrors) { $Code = 4 }
$Seconds = [int]$Timer.Elapsed.TotalSeconds
$Commit = (& git -c safe.directory=* -C $ProjectRoot rev-parse --short HEAD 2>$null)

$Result = [ordered]@{
	script = $ResPath; args = $ScriptArgs; exit = $Code; timed_out = (-not $Finished); seconds = $Seconds
	commit = $Commit; root = $ProjectRoot; log = $Log; time = (Get-Date -Format s)
}
$Result | ConvertTo-Json | Set-Content -LiteralPath (Join-Path $LogDir "result.json") -Encoding utf8

$DigestArgs = @((Join-Path $PSScriptRoot "log_digest.py"), $Log, "$Log.err", "--max", $MaxLines)
if ($Filter -ne "") { $DigestArgs += @("--filter", $Filter) }
if ($Json) {
	$Digest = (& python @DigestArgs --json) -join "`n" | ConvertFrom-Json
	$Result["digest"] = $Digest
	$Result | ConvertTo-Json -Depth 6
} else {
	$State = if (-not $Finished) { "TIMEOUT" } elseif ($Code -eq 0) { "ok" } elseif ($ScriptErrors) { "SCRIPT ERRORS" } else { "FAILED" }
	Write-Host "RUN $ResPath $State (exit $Code) in ${Seconds}s at $Commit; log $Log"
	& python @DigestArgs
}
exit $Code
