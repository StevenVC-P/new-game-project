param(
	# Any worktree of the repo; the hooks go into the shared .git/hooks, so one install covers all.
	[string]$RepoPath = "",
	[switch]$Uninstall,
	[switch]$Check
)

# Installs the repo's git-level guard (scripts/dev/githooks): pre-push refuses pushes from Claude Code
# processes, reference-transaction refuses changes to develop/main/master while a sprint runs. Both
# act only on processes Claude Code started or sprint processes; the owner's own git is unaffected.
# Never overwrites a hook it didn't install (those have no "ngg-guard" line); -Uninstall removes
# only its own. Hooks are written with LF line endings, which Git for Windows' sh needs.
#   .\scripts\dev\install_git_hooks.ps1 [-Check | -Uninstall]

$ErrorActionPreference = "Stop"
if ($RepoPath -eq "") { $RepoPath = (Resolve-Path (Join-Path $PSScriptRoot "..\..")).Path }
$Common = (& git -c safe.directory=* -C $RepoPath rev-parse --path-format=absolute --git-common-dir).Trim()
$HooksDir = Join-Path $Common "hooks"
$Configured = (& git -c safe.directory=* -C $RepoPath config --get core.hooksPath 2>$null)
if ($Configured) { Write-Host "WARNING: core.hooksPath is '$Configured', so git ignores $HooksDir; these hooks would not run." }
New-Item -ItemType Directory -Force -Path $HooksDir | Out-Null
$Source = Join-Path $PSScriptRoot "githooks"
$Problems = 0
foreach ($Name in @("pre-push", "reference-transaction")) {
	$Target = Join-Path $HooksDir $Name
	$Ours = (Test-Path -LiteralPath $Target) -and (Select-String -LiteralPath $Target -SimpleMatch "ngg-guard" -Quiet)
	$Foreign = (Test-Path -LiteralPath $Target) -and -not $Ours
	if ($Check) {
		$State = if ($Ours) { "installed" } elseif ($Foreign) { "OTHER HOOK PRESENT" } else { "missing" }
		if (-not $Ours) { $Problems += 1 }
		Write-Host ("{0,-22} {1}  ({2})" -f $Name, $State, $Target)
		continue
	}
	if ($Uninstall) {
		if ($Ours) { Remove-Item -LiteralPath $Target; Write-Host "removed $Target" }
		continue
	}
	if ($Foreign) { Write-Host "SKIPPED ${Name}: $Target exists and isn't ours; merge it by hand."; $Problems += 1; continue }
	$Text = [IO.File]::ReadAllText((Join-Path $Source $Name)) -replace "`r`n", "`n"
	[IO.File]::WriteAllText($Target, $Text, (New-Object System.Text.UTF8Encoding($false)))
	Write-Host "installed $Target"
}
exit ([int]($Problems -gt 0))
