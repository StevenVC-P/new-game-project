# Shared helpers for scripts/dev and the runners in scripts/. Dot-source it:
#   . (Join-Path $PSScriptRoot "godot_common.ps1")
#
# Resolve-GodotBin: GODOT_BIN, then this worktree's .godot-exe, then the main folder's. Worktrees
#   don't get the untracked .godot-exe, and the path is never hard-coded (AGENTS.md).
# Get-GodotCount / Wait-GodotSlot: the owner's limit is four Godot processes at once across every
#   worktree, the editor included. A console run is a wrapper plus the engine it starts, so a run
#   counts once: engines, plus wrappers whose engine hasn't started yet. NGG_GODOT_LIMIT overrides 4.
# NGG_QUIET_LOGS: dev runs mute the household lifecycle log (City.log_household_lifecycle_event),
#   whose prints cost 50-200 ms each when output lands under the workspace (PERF1). Set it to 0
#   before running to keep the log.

if ([string]::IsNullOrEmpty($env:NGG_QUIET_LOGS)) { $env:NGG_QUIET_LOGS = "1" }

function Get-NggProjectRoot {
	return (Resolve-Path (Join-Path $PSScriptRoot "..\..")).Path
}

function Read-GodotExeFile([string]$Path) {
	if (-not (Test-Path -LiteralPath $Path)) { return $null }
	$Line = Get-Content -LiteralPath $Path -TotalCount 1
	if ($null -eq $Line) { return $null }
	return $Line.Trim()
}

function Resolve-GodotBin([string]$Root = "") {
	if ($Root -eq "") { $Root = Get-NggProjectRoot }
	$Candidates = @()
	if (-not [string]::IsNullOrWhiteSpace($env:GODOT_BIN)) { $Candidates += $env:GODOT_BIN.Trim() }
	$Candidates += (Read-GodotExeFile (Join-Path $Root ".godot-exe"))
	$Common = (& git -c safe.directory=* -C $Root rev-parse --path-format=absolute --git-common-dir 2>$null)
	if ($LASTEXITCODE -eq 0 -and $Common) {
		$Candidates += (Read-GodotExeFile (Join-Path (Split-Path -Parent $Common) ".godot-exe"))
	}
	foreach ($Candidate in $Candidates) {
		if (-not [string]::IsNullOrWhiteSpace($Candidate) -and (Test-Path -LiteralPath $Candidate)) { return $Candidate }
	}
	return $null
}

function Get-GodotLimit {
	$Limit = 4
	if ($env:NGG_GODOT_LIMIT -match '^\d+$') { $Limit = [int]$env:NGG_GODOT_LIMIT }
	return $Limit
}

function Get-GodotCount {
	$All = @(Get-CimInstance Win32_Process -Filter "Name LIKE 'Godot%'" -ErrorAction SilentlyContinue)
	$Engines = @($All | Where-Object { $_.Name -notlike "*_console*" })
	$Wrappers = @($All | Where-Object { $_.Name -like "*_console*" })
	$Parents = @($Engines | ForEach-Object { $_.ParentProcessId })
	$Waiting = @($Wrappers | Where-Object { $Parents -notcontains $_.ProcessId })
	return $Engines.Count + $Waiting.Count
}

# Waits until a Godot process may start. Returns $false if it waited longer than the timeout.
function Wait-GodotSlot([int]$TimeoutSeconds = 3600) {
	$Limit = Get-GodotLimit
	$Started = Get-Date
	$Said = $false
	while ((Get-GodotCount) -ge $Limit) {
		if (-not $Said) {
			Write-Host "waiting for a Godot slot ($Limit in use; the owner's limit)"
			$Said = $true
		}
		if (((Get-Date) - $Started).TotalSeconds -gt $TimeoutSeconds) { return $false }
		Start-Sleep -Seconds 3
	}
	return $true
}

# Stops a process and its children (a console run's engine), by id only: never by name, which
# would also stop the owner's editor or game.
function Stop-ProcessTree([int]$ProcessId) {
	& taskkill.exe /PID $ProcessId /T /F 2>$null | Out-Null
}
