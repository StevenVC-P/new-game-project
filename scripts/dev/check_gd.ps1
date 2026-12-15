[CmdletBinding(PositionalBinding = $false)]
param(
	# GDScript files to check (paths from the project root). With -Changed, also every .gd file
	# changed against -Base (default HEAD), staged, unstaged or untracked.
	[Parameter(ValueFromRemainingArguments = $true)][string[]]$Files = @(),
	[switch]$Changed,
	[string]$Base = "HEAD"
)

# Fast parse and compile check of single GDScript files (godot --check-only, about a second each),
# for use while editing. It is not the gate: the import pass (scripts/validate_project.ps1) and the
# tests still decide. A new class_name script needs that import pass before others can see it.
# Prints one line per file and the errors of failures. Exits 1 if any file fails.
#   .\scripts\dev\check_gd.ps1 -Changed
#   .\scripts\dev\check_gd.ps1 scripts/domain/home_ladder.gd

$ErrorActionPreference = "Stop"
. (Join-Path $PSScriptRoot "godot_common.ps1")
$Root = Get-NggProjectRoot
$Godot = Resolve-GodotBin $Root
if (-not $Godot) { Write-Host "ERROR: Godot not found (GODOT_BIN or .godot-exe)."; exit 3 }

if ($Changed) {
	$Files += @(& git -c safe.directory=* -C $Root diff --name-only --diff-filter=AMR $Base -- "*.gd")
	$Files += @(& git -c safe.directory=* -C $Root ls-files --others --exclude-standard -- "*.gd")
}
$Files = @($Files | Where-Object { $_ } | ForEach-Object { $_ -replace '\\', '/' } | Sort-Object -Unique)
if ($Files.Count -eq 0) { Write-Host "check_gd: no GDScript files to check."; exit 0 }

$Dir = Join-Path $Root ("test-logs/check/" + (Get-Date -Format "yyyyMMdd-HHmmss"))
New-Item -ItemType Directory -Force -Path $Dir | Out-Null
$Failed = 0
$NewClass = @()
foreach ($File in $Files) {
	$Path = Join-Path $Root $File
	if (-not (Test-Path -LiteralPath $Path)) { continue }
	if (Select-String -LiteralPath $Path -Pattern '^class_name\s' -Quiet) {
		$Known = Select-String -LiteralPath (Join-Path $Root ".godot/global_script_class_cache.cfg") -SimpleMatch "res://$File" -Quiet -ErrorAction SilentlyContinue
		if (-not $Known) { $NewClass += $File }
	}
	$Log = Join-Path $Dir (($File -replace '[\\/]', '_') + ".log")
	if (-not (Wait-GodotSlot)) { Write-Host "ERROR: no Godot slot came free."; exit 124 }
	$Process = Start-Process -FilePath $Godot -ArgumentList "--headless --path `"$Root`" --check-only --script res://$File" -WorkingDirectory $Root -PassThru -NoNewWindow -RedirectStandardOutput $Log -RedirectStandardError "$Log.err"
	$null = $Process.Handle
	if (-not $Process.WaitForExit(120000)) { Stop-ProcessTree $Process.Id }
	if ($Process.ExitCode -eq 0) {
		Write-Host "ok    $File"
	} else {
		$Failed += 1
		Write-Host "FAIL  $File"
		& python (Join-Path $PSScriptRoot "log_digest.py") $Log "$Log.err" --max 6 --tail 0 | Select-Object -Skip 1 | ForEach-Object { Write-Host "      $_" }
	}
}
if ($NewClass.Count -gt 0) {
	Write-Host "note: new class_name script(s) not yet imported: $($NewClass -join ', '). Run scripts/validate_project.ps1 before tests, or other scripts can't see them."
}
Write-Host ("check_gd: {0} of {1} file(s) ok" -f ($Files.Count - $Failed), $Files.Count)
exit ([int]($Failed -gt 0))
