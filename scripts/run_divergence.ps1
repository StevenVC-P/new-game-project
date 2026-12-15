param(
	# A name for this set of runs; logs go to test-logs/div/<Label>/.
	[Parameter(Mandatory = $true)][string]$Label,
	[string[]]$Environments = @("rocky_highland", "fertile_valley", "forested", "marginal", "balanced"),
	[string[]]$Conditions = @("ordinary", "stressed"),
	[string[]]$Policies = @("none"),
	[int]$Starts = 12,
	[int]$Years = 6,
	# Extra arguments for every run, e.g. "--meta=no_quarry_deposits".
	[string]$Extra = "",
	# The worktree to run in (a fixed commit for a baseline); defaults to this one.
	[string]$ProjectRoot = "",
	# Three by default, keeping the fourth of the owner's four Godot processes free for tests.
	[int]$Parallel = 3,
	# Don't start another Godot process with less free memory than this.
	[int]$MinFreeMB = 3000,
	[string]$GodotBin = $env:GODOT_BIN
)

# Runs tests/sim/divergence_check.gd once per environment, condition and policy, at most $Parallel
# Godot processes at once (the owner's limit is four), waiting while free memory is low. Each run's
# log is written to a file (piping stalls Godot on Windows).
#   .\scripts\run_divergence.ps1 -Label B0
#   .\scripts\run_divergence.ps1 -Label S1b-off -Extra "--meta=no_quarry_deposits" -Starts 8
# Then: .\scripts\compare_divergence.ps1 -Base B0 -New S1b

$ErrorActionPreference = "Stop"
$Here = (Resolve-Path (Join-Path (Split-Path -Parent $MyInvocation.MyCommand.Path) "..")).Path
if ($ProjectRoot -eq "") { $ProjectRoot = $Here }
$ProjectRoot = (Resolve-Path $ProjectRoot).Path
# Godot from GODOT_BIN, this worktree's .godot-exe or the main folder's; the four-process limit
# counts every Godot process on the machine, so parallel batches and tests share it.
. (Join-Path $PSScriptRoot "dev/godot_common.ps1")
if ([string]::IsNullOrWhiteSpace($GodotBin)) { $GodotBin = Resolve-GodotBin $Here }
if (-not $GodotBin) { throw "Godot not found: set GODOT_BIN or the main folder's .godot-exe." }
$Limit = Get-GodotLimit
$OutDir = Join-Path $Here "test-logs/div/$Label"
New-Item -ItemType Directory -Force -Path $OutDir | Out-Null
$Commit = (& git -c safe.directory=* -C $ProjectRoot rev-parse --short HEAD)
# The runner's own process id, so the whole batch can be stopped (its Godot runs are its children).
Set-Content -LiteralPath (Join-Path $OutDir "run.txt") -Value @("label $Label", "runner pid $PID", "commit $Commit", "root $ProjectRoot", "starts $Starts years $Years", "extra $Extra", "started $(Get-Date -Format s)") -Encoding utf8

$Jobs = New-Object System.Collections.Queue
foreach ($Condition in $Conditions) { foreach ($Policy in $Policies) { foreach ($Environment in $Environments) {
	$Jobs.Enqueue(@{ name = "${Environment}_${Condition}_${Policy}"; args = "--environments=$Environment --conditions=$Condition --policies=$Policy --starts=$Starts --years=$Years $Extra" })
} } }

function Get-FreeMB { [int]((Get-CimInstance Win32_OperatingSystem).FreePhysicalMemory / 1024) }

$Total = $Jobs.Count
$Running = @()
# A run that exits non-zero or can't load its scripts (a fresh worktree run before its import pass
# dies this way, yet used to be reported as finished) counts as failed. A runtime script error
# doesn't stop the run, but it aborts that day's loop, so it is named as a warning.
$Failed = @()
$Erred = @()
$Timer = [System.Diagnostics.Stopwatch]::StartNew()
while ($Jobs.Count -gt 0 -or $Running.Count -gt 0) {
	while ($Jobs.Count -gt 0 -and $Running.Count -lt $Parallel -and (Get-FreeMB) -ge $MinFreeMB -and (Get-GodotCount) -lt $Limit) {
		$Job = $Jobs.Dequeue()
		$Log = Join-Path $OutDir "$($Job.name).log"
		$Arguments = "--headless --path `"$ProjectRoot`" --script res://tests/sim/divergence_check.gd -- $($Job.args)"
		$Process = Start-Process -FilePath $GodotBin -ArgumentList $Arguments -WorkingDirectory $ProjectRoot -PassThru -NoNewWindow -RedirectStandardOutput $Log -RedirectStandardError "$Log.err"
		$null = $Process.Handle
		$Running += @{ job = $Job; process = $Process; started = Get-Date }
		Write-Host ("start  {0} (free {1} MB)" -f $Job.name, (Get-FreeMB))
	}
	Start-Sleep -Seconds 5
	$Still = @()
	foreach ($Run in $Running) {
		if (-not $Run.process.HasExited) { $Still += $Run; continue }
		Write-Host ("done   {0} exit {1} in {2:n0} s" -f $Run.job.name, $Run.process.ExitCode, ((Get-Date) - $Run.started).TotalSeconds)
		$ErrLog = Join-Path $OutDir "$($Run.job.name).log.err"
		$HasErr = Test-Path -LiteralPath $ErrLog
		if ($Run.process.ExitCode -ne 0 -or ($HasErr -and (Select-String -LiteralPath $ErrLog -Pattern "Parse Error|Could not find type|Failed to load script" -Quiet))) { $Failed += $Run.job.name }
		elseif ($HasErr -and (Select-String -LiteralPath $ErrLog -Pattern "SCRIPT ERROR" -Quiet)) { $Erred += $Run.job.name }
	}
	$Running = $Still
}
if ($Failed.Count -gt 0) {
	$Summary = "failed {0} of {1} runs $(Get-Date -Format s) after {2:n0} s: {3}" -f $Failed.Count, $Total, $Timer.Elapsed.TotalSeconds, ($Failed -join ", ")
} else {
	$Summary = "finished {0} runs $(Get-Date -Format s) after {1:n0} s" -f $Total, $Timer.Elapsed.TotalSeconds
}
if ($Erred.Count -gt 0) { $Summary += "; script errors (see .log.err) in {0}: {1}" -f $Erred.Count, ($Erred -join ", ") }
Add-Content -LiteralPath (Join-Path $OutDir "run.txt") -Value $Summary
Write-Host ("{0}: {1}" -f $Summary, $OutDir)
if ($Failed.Count -gt 0) { exit 1 }
