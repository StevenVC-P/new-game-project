param(
	[Parameter(Position = 0)][ValidateSet("start", "launch", "status", "end")][string]$Action = "status",
	# The sprint's name (default: today's date). Its branch is sprint/<name>/base.
	[string]$Name = "",
	# What the sprint starts from.
	[string]$Base = "chore/autonomous-studio",
	# Unmerged branches to merge into the sprint's base at the start, e.g. feature/families-lead-play.
	[string[]]$Include = @(),
	# The sprint's worktree (default: ngg-sprint beside the main folder).
	[string]$Path = "",
	# launch: the first message for the director (default: "/sprint-loop start").
	[string]$Prompt = "",
	[switch]$DryRun
)

# The owner's controls for an autonomous sprint (docs/sprint/README.md).
#   start   make the sprint's branch and worktree from -Base, merge -Include, write the sprint lock
#           (<git common dir>/ngg-sprint.lock: while it exists no Claude Code process may change
#           develop, main or master), install the git hooks, and stamp docs/sprint/BOARD.md.
#           -DryRun checks names and trial-merges -Include without changing anything.
#   launch  open Claude Code in the sprint's worktree with NGG_SPRINT=1 (or open that folder in VS Code).
#   status  scripts/dev/status.ps1 in the sprint's worktree.
#   end     remove the lock (the owner's step: agents can't). The branch and worktree stay for review.
#   .\scripts\dev\sprint.ps1 start -Name 2026-11-28 -Include feature/families-lead-play -DryRun

$ErrorActionPreference = "Stop"
$Here = (Resolve-Path (Join-Path $PSScriptRoot "..\..")).Path
function Invoke-Git([string]$Dir, [string[]]$GitArgs) {
	$Previous = $ErrorActionPreference
	$ErrorActionPreference = "Continue"
	$Out = & git -c safe.directory=* -C $Dir @GitArgs 2>&1
	$script:GitCode = $LASTEXITCODE
	$ErrorActionPreference = $Previous
	return $Out
}
$Common = ([string](Invoke-Git $Here @("rev-parse", "--path-format=absolute", "--git-common-dir"))).Trim()
$MainFolder = Split-Path -Parent $Common
$LockFile = Join-Path $Common "ngg-sprint.lock"
if ($Path -eq "") { $Path = Join-Path (Split-Path -Parent $MainFolder) "ngg-sprint" }
if ($Name -eq "") { $Name = Get-Date -Format "yyyy-MM-dd" }
$Branch = "sprint/$Name/base"

switch ($Action) {
	"status" {
		$Dir = if (Test-Path -LiteralPath $Path) { $Path } else { $Here }
		& powershell.exe -NoProfile -ExecutionPolicy Bypass -File (Join-Path $Dir "scripts/dev/status.ps1")
		if (Test-Path -LiteralPath $LockFile) { Write-Host "sprint lock: $(Get-Content -LiteralPath $LockFile -Raw)" } else { Write-Host "no sprint lock" }
	}
	"start" {
		$Problems = @()
		if (Test-Path -LiteralPath $LockFile) { $Problems += "a sprint is already active: $(Get-Content -LiteralPath $LockFile -Raw)" }
		if (Test-Path -LiteralPath $Path) { $Problems += "$Path already exists" }
		$null = Invoke-Git $Here @("rev-parse", "--verify", "--quiet", "refs/heads/$Branch")
		if ($script:GitCode -eq 0) { $Problems += "branch $Branch already exists" }
		foreach ($Ref in @($Base) + $Include) {
			$null = Invoke-Git $Here @("rev-parse", "--verify", "--quiet", "$Ref^{commit}")
			if ($script:GitCode -ne 0) { $Problems += "no such branch or commit: $Ref" }
		}
		Write-Host "sprint ${Name}: branch $Branch from $Base$(if ($Include) { ' + ' + ($Include -join ' + ') }) at $Path"
		foreach ($Ref in $Include) {
			$Trial = Invoke-Git $Here @("merge-tree", "--write-tree", "--name-only", $Base, $Ref)
			if ($script:GitCode -eq 0) { Write-Host "  trial merge of $Ref into ${Base}: clean" }
			else { $Problems += "trial merge of $Ref into $Base conflicts: $(($Trial | Select-Object -Skip 1 | Select-Object -First 8) -join ', ')" }
		}
		if ($Problems) { $Problems | ForEach-Object { Write-Host "  PROBLEM: $_" }; exit 1 }
		if ($DryRun) { Write-Host "dry run: nothing changed"; exit 0 }

		$Out = Invoke-Git $Here @("worktree", "add", "-b", $Branch, $Path, $Base)
		if ($script:GitCode -ne 0) { Write-Host ($Out -join "`n"); exit 1 }
		foreach ($Ref in $Include) {
			$Out = Invoke-Git $Path @("merge", "--no-ff", "-m", "Sprint ${Name}: start from $Ref", $Ref)
			if ($script:GitCode -ne 0) { $null = Invoke-Git $Path @("merge", "--abort"); Write-Host "merge of $Ref failed and was aborted:`n$($Out -join "`n")"; exit 1 }
		}
		$Started = Get-Date -Format s
		[ordered]@{ name = $Name; branch = $Branch; worktree = $Path; base = $Base; include = $Include; started = $Started } | ConvertTo-Json | Set-Content -LiteralPath $LockFile -Encoding utf8
		& powershell.exe -NoProfile -ExecutionPolicy Bypass -File (Join-Path $Path "scripts/dev/install_git_hooks.ps1") -RepoPath $Path
		$BoardFile = Join-Path $Path "docs/sprint/BOARD.md"
		$Text = [IO.File]::ReadAllText($BoardFile)
		$From = $Base + $(if ($Include) { " + " + ($Include -join " + ") } else { "" })
		$Text = $Text.Replace("{{SPRINT}}", $Name).Replace("{{BRANCH}}", $Branch).Replace("{{WORKTREE}}", (Split-Path -Leaf $Path)).Replace("{{FROM}}", $From).Replace("{{STARTED}}", $Started)
		[IO.File]::WriteAllText($BoardFile, $Text, (New-Object System.Text.UTF8Encoding($false)))
		$null = Invoke-Git $Path @("add", "docs/sprint/BOARD.md")
		$null = Invoke-Git $Path @("commit", "-q", "-m", "Sprint ${Name}: start ($From)")
		Write-Host "started. Next: .\scripts\dev\sprint.ps1 launch -Name $Name   (or open $Path in VS Code), then paste the mission prompt."
	}
	"launch" {
		if (-not (Test-Path -LiteralPath $Path)) { Write-Host "no sprint worktree at $Path; run start first"; exit 1 }
		$env:NGG_SPRINT = "1"
		$env:GIT_CONFIG_COUNT = "1"
		$env:GIT_CONFIG_KEY_0 = "remote.origin.pushurl"
		$env:GIT_CONFIG_VALUE_0 = "no-push://sprint-sessions-never-push"
		Set-Location $Path
		if ($Prompt -eq "") { $Prompt = "/sprint-loop start" }
		& claude $Prompt
	}
	"end" {
		if ($env:CLAUDECODE -eq "1") { Write-Host "Ending a sprint is the owner's step; run it in your own terminal."; exit 1 }
		if (-not (Test-Path -LiteralPath $LockFile)) { Write-Host "no sprint lock"; exit 0 }
		$Lock = Get-Content -LiteralPath $LockFile -Raw | ConvertFrom-Json
		Remove-Item -LiteralPath $LockFile
		$Count = [string](Invoke-Git $Here @("rev-list", "--count", "develop..$($Lock.branch)"))
		Write-Host "sprint $($Lock.name) ended: lock removed. $($Lock.branch) holds $Count commits beyond develop, in $($Lock.worktree); its report is docs/sprint/BOARD.md there. Nothing was merged or deleted."
	}
}
