param(
	# Wildcard on test names (run_tests.ps1 -Filter). "*" is the full gate; anything else is partial.
	[string]$Filter = "*",
	[switch]$SkipValidate,
	[int]$Parallel = 4,
	[switch]$Json
)

# The pre-commit and pre-merge gate in one call: the headless import pass, every rules test
# (scripts/run_tests.ps1, within the four-process limit), and a digest of each failure's log.
# Prints a few lines instead of seventy, and records the result in test-logs/last_gate.json, which
# scripts/dev/status.ps1 shows at session start. Exit 0 pass, 1 test failures, 2 validation failed.
#   .\scripts\dev\gate.ps1
#   .\scripts\dev\gate.ps1 -Filter "town_petitions*"   (partial: never enough for a milestone)
# The known flaky world_map_flow_validation is rerun once by run_tests.ps1.

$ErrorActionPreference = "Stop"
. (Join-Path $PSScriptRoot "godot_common.ps1")
$Root = Get-NggProjectRoot
Set-Location $Root
$Godot = Resolve-GodotBin $Root
if (-not $Godot) { Write-Host "GATE ERROR: Godot not found (GODOT_BIN or the main folder's .godot-exe)."; exit 2 }
$env:GODOT_BIN = $Godot
$Stamp = Get-Date -Format "yyyyMMdd-HHmmss"
$GateDir = Join-Path $Root "test-logs/gate-$Stamp"
New-Item -ItemType Directory -Force -Path $GateDir | Out-Null
$Branch = (& git -c safe.directory=* rev-parse --abbrev-ref HEAD 2>$null)
$Commit = (& git -c safe.directory=* rev-parse --short HEAD 2>$null)
$Dirty = @(& git -c safe.directory=* status --porcelain 2>$null).Count
$Digest = Join-Path $PSScriptRoot "log_digest.py"
$Result = [ordered]@{
	time = (Get-Date -Format s); branch = $Branch; commit = $Commit; uncommitted = $Dirty
	filter = $Filter; partial = ($Filter -ne "*"); validate = "skipped"; total = 0; passed = 0
	failed = @(); summary = ""; dir = $GateDir
}

function Save-Result {
	$Text = $Result | ConvertTo-Json -Depth 5
	Set-Content -LiteralPath (Join-Path $GateDir "gate.json") -Value $Text -Encoding utf8
	Set-Content -LiteralPath (Join-Path $Root "test-logs/last_gate.json") -Value $Text -Encoding utf8
}

$Head = "GATE $Branch @ $Commit" + $(if ($Dirty) { " (+$Dirty uncommitted)" } else { "" })
if (-not $SkipValidate) {
	$ValidateLog = Join-Path $GateDir "validate.log"
	$Timer = [Diagnostics.Stopwatch]::StartNew()
	if (-not (Wait-GodotSlot)) { Write-Host "$Head | no Godot slot came free"; exit 2 }
	& powershell.exe -NoProfile -ExecutionPolicy Bypass -File (Join-Path $Root "scripts/validate_project.ps1") *> $ValidateLog
	$ValidateCode = $LASTEXITCODE
	$Result.validate = if ($ValidateCode -eq 0) { "ok" } else { "FAILED" }
	if ($ValidateCode -ne 0) {
		Save-Result
		Write-Host "$Head | validate FAILED ($([int]$Timer.Elapsed.TotalSeconds)s); tests not run (a parse error fails every test after it)"
		& python $Digest $ValidateLog --max 12 --tail 4
		exit 2
	}
	$Head += " | validate ok ($([int]$Timer.Elapsed.TotalSeconds)s)"
}

$TestsLog = Join-Path $GateDir "run_tests.log"
$Summary = Join-Path $GateDir "summary.txt"
$Timer = [Diagnostics.Stopwatch]::StartNew()
& powershell.exe -NoProfile -ExecutionPolicy Bypass -File (Join-Path $Root "scripts/run_tests.ps1") -Filter $Filter -Parallel $Parallel -OutFile $Summary *> $TestsLog
$Lines = @()
if (Test-Path -LiteralPath $Summary) { $Lines = @(Get-Content -LiteralPath $Summary -Encoding utf8 | Select-Object -Skip 1) }
$Result.summary = $Summary
$Result.total = $Lines.Count
$Bad = @($Lines | Where-Object { $_ -match '^(FAIL|TIMEOUT|ERRORS)\s' })
$Result.passed = $Lines.Count - $Bad.Count
foreach ($Line in $Bad) {
	$Parts = $Line -split '\s+', 4
	$Log = $Parts[3].Trim()
	$First = (& python $Digest $Log "$Log.err" --json | ConvertFrom-Json).errors | Select-Object -First 1
	$Message = if ($First) { "$($First.message) $(if ($First.where) { '@ ' + $First.where })" } else { "(no error line; see the log)" }
	$Result.failed += [ordered]@{ test = $Parts[1]; status = $Parts[0]; seconds = $Parts[2]; log = $Log; first_error = $Message.Trim() }
}
Save-Result

$Scope = if ($Result.partial) { " (partial: $Filter)" } else { "" }
if ($Result.total -eq 0) {
	Write-Host "$Head | no tests ran$Scope; see $TestsLog"
	exit 1
}
Write-Host ("$Head | tests {0} of {1} pass$Scope ({2}s)" -f $Result.passed, $Result.total, [int]$Timer.Elapsed.TotalSeconds)
foreach ($Failure in $Result.failed) {
	Write-Host ("  {0} {1} ({2}): {3}" -f $Failure.status, $Failure.test, $Failure.seconds, $Failure.first_error)
	Write-Host ("    log {0}" -f $Failure.log)
}
if ($Json) { $Result | ConvertTo-Json -Depth 5 }
exit ([int]($Bad.Count -gt 0))
