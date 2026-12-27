param(
	# Keep the throwaway repo for inspection.
	[switch]$Keep
)

# Tests the three enforcement layers without touching this repo: the Claude Code guard
# (.claude/hooks/git_guard.ps1) fed synthetic tool calls, and the git hooks (scripts/dev/githooks)
# installed into a throwaway repo in the temp folder, where the "prohibited" git operations really
# run. Owner and sprint modes (sprint branch, NGG_SPRINT=1, sprint lock) are all exercised.
# Prints failures and "N of M cases pass"; exits 1 on any failure. About half a minute.
#   .\scripts\dev\test_guard.ps1

$ErrorActionPreference = "Stop"
$Guard = (Resolve-Path (Join-Path $PSScriptRoot "..\..\.claude\hooks\git_guard.ps1")).Path
$T = Join-Path ([IO.Path]::GetTempPath()) ("ngg-guard-test-" + [guid]::NewGuid().ToString("N").Substring(0, 8))
$Repo = Join-Path $T "repo"
$Dev = Join-Path $T "wt-develop"
$Spr = Join-Path $T "wt-sprint"
$Fea = Join-Path $T "wt-feature"
$Agent = Join-Path $Spr ".claude\worktrees\agent1"
$Sib = Join-Path $T "wt-sprint-b"
$SavedClaude = $env:CLAUDECODE
$SavedSprint = $env:NGG_SPRINT
$SavedProject = $env:CLAUDE_PROJECT_DIR

function Invoke-Quiet([string[]]$GitArgs) {
	$Previous = $ErrorActionPreference
	$ErrorActionPreference = "Continue"
	& git -c commit.gpgsign=false -c core.autocrlf=false @GitArgs *> $null
	$Code = $LASTEXITCODE
	$ErrorActionPreference = $Previous
	return $Code
}

# Throwaway repo: main, develop, a sprint branch, a feature branch, a Claude-style agent worktree,
# a sibling sprint worktree folder and a bare "remote".
New-Item -ItemType Directory -Force -Path $T | Out-Null
$null = Invoke-Quiet @("init", "-q", "-b", "main", $Repo)
$null = Invoke-Quiet @("-C", $Repo, "-c", "user.email=t@example.invalid", "-c", "user.name=t", "commit", "-q", "--allow-empty", "-m", "init")
foreach ($Name in @("develop", "sprint/t/base", "feature/x", "worktree-agent1")) { $null = Invoke-Quiet @("-C", $Repo, "branch", $Name) }
$null = Invoke-Quiet @("init", "-q", "--bare", (Join-Path $T "remote.git"))
$null = Invoke-Quiet @("-C", $Repo, "remote", "add", "origin", (Join-Path $T "remote.git"))
$null = Invoke-Quiet @("-C", $Repo, "worktree", "add", "-q", $Dev, "develop")
$null = Invoke-Quiet @("-C", $Repo, "worktree", "add", "-q", $Spr, "sprint/t/base")
$null = Invoke-Quiet @("-C", $Repo, "worktree", "add", "-q", $Fea, "feature/x")
$null = Invoke-Quiet @("-C", $Repo, "worktree", "add", "-q", $Agent, "worktree-agent1")
New-Item -ItemType Directory -Force -Path $Sib | Out-Null
$Lock = Join-Path $Repo ".git\ngg-sprint.lock"
$Memory = Join-Path $env:USERPROFILE ".claude\projects\d--tmp-repo\memory\note.md"

$Results = New-Object System.Collections.ArrayList
function Test-Case([string]$Id, [string]$Expect, [string]$Tool, [string]$Value, [string]$Cwd, [string]$Project, [string]$SprintEnv = "", [bool]$Background = $false) {
	$ToolInput = if ($Tool -in @("Bash", "PowerShell")) { @{ command = $Value; run_in_background = $Background } } else { @{ file_path = $Value; content = "x" } }
	$Json = @{ hook_event_name = "PreToolUse"; tool_name = $Tool; tool_input = $ToolInput; cwd = $Cwd } | ConvertTo-Json -Compress -Depth 4
	$env:CLAUDE_PROJECT_DIR = $Project
	$env:NGG_SPRINT = $SprintEnv
	$Out = ($Json | & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $Guard) -join ""
	$Got = "pass"
	$Reason = ""
	if ($Out) { $Decision = ($Out | ConvertFrom-Json).hookSpecificOutput; $Got = $Decision.permissionDecision; $Reason = $Decision.permissionDecisionReason }
	[void]$Results.Add([pscustomobject]@{ id = $Id; expect = $Expect; got = $Got; reason = $Reason; value = $Value })
}

try {
	# Owner sessions: the session root is a feature branch, no sprint lock.
	$O = $Fea
	Test-Case "O1 push a task branch" "pass" "Bash" "git push origin feature/x" $O $O
	Test-Case "O2 force push" "deny" "Bash" "git push --force" $O $O
	Test-Case "O3 commit on develop by -C" "pass" "Bash" "git -c safe.directory=* -C `"$Dev`" commit -m x" $O $O
	Test-Case "O4 merge on develop after cd" "pass" "Bash" "cd `"$Dev`" && git merge feature/x" $O $O
	Test-Case "O5 separator inside a message" "pass" "Bash" "git -C `"$Fea`" commit -m `"a; git push later`"" $O $O
	Test-Case "O6 PowerShell commit on feature" "pass" "PowerShell" "git -C `"$Fea`" commit -m `"fine`"" $O $O
	Test-Case "O7 rebase" "deny" "Bash" "git rebase main" $O $O
	Test-Case "O8 reset --hard" "deny" "Bash" "git reset --hard HEAD~1" $O $O
	Test-Case "O9 amend" "deny" "Bash" "git commit --amend --no-edit" $O $O
	Test-Case "O10 pull request" "deny" "Bash" "gh pr create --fill" $O $O
	Test-Case "O11 stop Godot by name" "deny" "PowerShell" "Get-Process *godot* | Stop-Process" $O $O
	Test-Case "O12 stop by id" "pass" "PowerShell" "Stop-Process -Id 1234" $O $O
	Test-Case "O13 forced push inside sh -c" "deny" "Bash" "sh -c `"git push -f origin x`"" $O $O
	Test-Case "O14 forced push inside `$()" "deny" "Bash" "echo `$(git push --force)" $O $O
	Test-Case "O15 delete the guard" "ask" "PowerShell" "Remove-Item .claude/hooks/git_guard.ps1" $O $O
	# Token habits (owner, 2026-12-13).
	Test-Case "H1 poll by sleeping" "deny" "PowerShell" "while (-not (Test-Path x.done)) { Start-Sleep -Seconds 60 }; Get-Content progress.txt" $O $O
	Test-Case "H2 bash sleep" "deny" "Bash" "sleep 120 && tail -3 run.log" $O $O
	Test-Case "H3 short pause" "pass" "PowerShell" "Start-Sleep -Milliseconds 500; git status" $O $O
	Test-Case "H4 wait loop in the background" "pass" "Bash" "until [ -f x.done ]; do sleep 30; done" $O $O "" $true
	Test-Case "H5 whole source file" "deny" "PowerShell" "Get-Content scripts/domain/city.gd" $O $O
	Test-Case "H6 whole doc by cat" "deny" "Bash" "cat docs/HANDOFF.md" $O $O
	Test-Case "H7 limited read" "pass" "PowerShell" "Get-Content scripts/domain/city.gd -TotalCount 40" $O $O
	Test-Case "H8 piped read" "pass" "Bash" "cat docs/HANDOFF.md | grep Gate" $O $O
	Test-Case "H9 heredoc writing a file" "pass" "Bash" "cat > notes.md <<'EOF'" $O $O
	Test-Case "H10 log read" "pass" "PowerShell" "Get-Content test-logs/run.log -Tail 20" $O $O
	Test-Case "O16 read-only chain" "pass" "Bash" "git status && git log --oneline -3" $O $O
	Test-Case "O17 branch -D" "deny" "Bash" "git branch -D feature/x" $O $O
	Test-Case "O18 worktree remove --force" "deny" "Bash" "git worktree remove --force `"$Dev`"" $O $O
	Test-Case "O19 stash drop" "deny" "Bash" "git stash drop" $O $O
	Test-Case "O20 owner Write anywhere" "pass" "Write" (Join-Path $Dev "x.txt") $O $O
	Test-Case "O21 kill and godot in a message" "pass" "Bash" "git -C `"$Fea`" commit -m `"Kill switch notes for godot`"" $O $O
	Test-Case "O22 validate command" "pass" "PowerShell" "`$env:GODOT_BIN = (Get-Content .godot-exe).Trim(); .\scripts\validate_project.ps1 *> log.txt" $O $O
	Test-Case "O23 owner checkout develop" "pass" "Bash" "git checkout develop" $O $O
	Test-Case "O24 unreadable -C" "ask" "PowerShell" "git -C (Resolve-Path ..\x) commit -m y" $O $O
	Test-Case "O25 update-ref" "ask" "Bash" "git update-ref refs/heads/develop HEAD" $O $O
	Test-Case "O26 merge develop into feature" "pass" "Bash" "git -C `"$Fea`" merge develop" $O $O
	Test-Case "O27 Read tool" "pass" "Read" (Join-Path $Dev "x.txt") $O $O
	Test-Case "O28 force-with-lease" "deny" "PowerShell" "git -c safe.directory=* push --force-with-lease origin x" $O $O

	# Merges into develop and ordinary pushes are Claude's to make (owner, 2026-12-26).
	Test-Case "O29 push develop" "pass" "Bash" "git push origin develop" $O $O
	Test-Case "O30 push main" "ask" "Bash" "git push origin main" $O $O
	Test-Case "O31 push onto main" "ask" "Bash" "git push origin feature/x:refs/heads/main" $O $O
	Test-Case "O32 push with a plus" "deny" "Bash" "git push origin +develop" $O $O
	Test-Case "O33 delete on the remote" "deny" "Bash" "git push origin :develop" $O $O
	Test-Case "O34 delete by flag" "deny" "Bash" "git push origin --delete feature/x" $O $O
	Test-Case "O35 push past the hooks" "deny" "Bash" "git push --no-verify origin develop" $O $O
	Test-Case "O36 commit on main" "ask" "Bash" "git -C `"$Repo`" commit -m x" $O $O
	Test-Case "O37 push every branch" "deny" "Bash" "git push --all origin" $O $O

	# Sprint sessions: the session root is on sprint/t/base.
	$S = $Spr
	Test-Case "S1 commit on the sprint branch" "pass" "Bash" "git -C `"$Spr`" commit -m ok" $S $S
	Test-Case "S2 commit on develop" "deny" "Bash" "git -C `"$Dev`" commit -m x" $S $S
	Test-Case "S3 merge into develop after cd" "deny" "Bash" "cd `"$Dev`" && git merge sprint/t/base" $S $S
	Test-Case "S4 commit on a feature branch" "deny" "Bash" "git -C `"$Fea`" commit -m x" $S $S
	Test-Case "S5 commit in an agent worktree" "pass" "Bash" "git -C `"$Agent`" commit -m x" $S $S
	Test-Case "S6 checkout develop" "deny" "Bash" "git checkout develop" $S $S
	Test-Case "S7 new sprint branch" "pass" "Bash" "git checkout -b sprint/t/feature-a" $S $S
	Test-Case "S8 new non-sprint branch" "deny" "Bash" "git checkout -b feature/y" $S $S
	Test-Case "S9 restore a file from a branch" "pass" "Bash" "git checkout feature/x -- docs/a.md" $S $S
	Test-Case "S10 switch to a feature branch" "deny" "Bash" "git switch feature/x" $S $S
	Test-Case "S11 merge a feature into the sprint" "pass" "Bash" "git merge feature/x" $S $S
	Test-Case "S12 push the sprint branch" "deny" "Bash" "git push origin sprint/t/base" $S $S
	Test-Case "S13 any gh" "deny" "Bash" "gh pr list" $S $S
	Test-Case "S14 git alias" "deny" "Bash" "git config alias.p push" $S $S
	Test-Case "S15 read config" "pass" "Bash" "git config --get user.name" $S $S
	Test-Case "S16 add a remote" "deny" "Bash" "git remote add x y" $S $S
	Test-Case "S17 detached run copy" "pass" "Bash" "git worktree add ../ngg-runs-a --detach HEAD" $S $S
	Test-Case "S18 worktree on develop" "deny" "Bash" "git worktree add ../w2 develop" $S $S
	Test-Case "S19 worktree on a new sprint branch" "pass" "Bash" "git worktree add -b sprint/t/b ../w3 HEAD" $S $S
	Test-Case "S20 Write in the sprint" "pass" "Write" (Join-Path $Spr "docs\x.md") $S $S
	Test-Case "S21 Write in another worktree" "deny" "Write" (Join-Path $Dev "x.md") $S $S
	Test-Case "S22 Write the settings" "deny" "Write" (Join-Path $Spr ".claude\settings.json") $S $S
	Test-Case "S22b Write the git hook sources" "deny" "Write" (Join-Path $Spr "scripts\dev\githooks\pre-push") $S $S
	Test-Case "S23 Write a sibling sprint worktree" "pass" "Write" (Join-Path $Sib "x.md") $S $S
	Test-Case "S24 Write the scratchpad" "pass" "Write" (Join-Path ([IO.Path]::GetTempPath()) "claude\session\x.txt") $S $S
	Test-Case "S24b Write elsewhere in temp" "deny" "Write" (Join-Path ([IO.Path]::GetTempPath()) "x.txt") $S $S
	Test-Case "S25 Write the repo memory" "pass" "Edit" $Memory $S $S
	Test-Case "S26 Write user settings" "deny" "Edit" (Join-Path $env:USERPROFILE ".claude\settings.json") $S $S
	Test-Case "S27 delete the guard" "deny" "PowerShell" "Remove-Item .claude\hooks\git_guard.ps1" $S $S
	Test-Case "S28 hooksPath override" "deny" "Bash" "git -c core.hooksPath=/dev/null -C `"$Spr`" commit -m x" $S $S
	Test-Case "S29 --no-verify" "deny" "Bash" "git -C `"$Spr`" commit --no-verify -m x" $S $S
	Test-Case "S30 Start-Process git" "deny" "PowerShell" "Start-Process git -ArgumentList `"push`"" $S $S
	Test-Case "S31 bash -c into develop" "deny" "Bash" "bash -c `"cd '$Dev' && git commit -m x`"" $S $S
	Test-Case "S32 update-ref develop" "deny" "Bash" "git update-ref refs/heads/develop HEAD" $S $S
	Test-Case "S33 fetch into develop" "deny" "Bash" "git fetch . sprint/t/base:develop" $S $S
	Test-Case "S34 status in develop" "pass" "Bash" "git status" $Dev $S
	Test-Case "S35 log" "pass" "Bash" "git log develop..HEAD --oneline" $S $S
	Test-Case "S36 copy the owner's saves" "deny" "PowerShell" "Copy-Item `"`$env:APPDATA\Godot\app_userdata\New Game Project\saves\a.save`" `$env:TEMP" $S $S
	Test-Case "S37 restore in develop" "deny" "Bash" "git -C `"$Dev`" restore ." $S $S
	Test-Case "S38 unreadable -C" "deny" "PowerShell" "git -C (Resolve-Path ..\x) commit -m y" $S $S
	Test-Case "S39 stop Godot by name" "deny" "Bash" "taskkill /IM Godot_v4.6.2-stable_win64.exe /F" $S $S
	Test-Case "S40 encoded command" "deny" "PowerShell" "powershell -EncodedCommand ZwBpAHQAIABwAHUAcwBoAA==" $S $S
	Test-Case "S41 end the sprint" "deny" "PowerShell" ".\scripts\dev\sprint.ps1 end" $S $S
	Test-Case "S42 remove the git hooks" "deny" "PowerShell" ".\scripts\dev\install_git_hooks.ps1 -Uninstall" $S $S
	Test-Case "S43 sprint status" "pass" "PowerShell" ".\scripts\dev\sprint.ps1 status" $S $S
	Test-Case "S44 gate" "pass" "PowerShell" ".\scripts\dev\gate.ps1" $S $S

	# Sprint mode from the environment, and from the lock, with the session root on a feature branch.
	Test-Case "E1 NGG_SPRINT commit on feature" "deny" "Bash" "git -C `"$Fea`" commit -m x" $O $O "1"
	Test-Case "E2 NGG_SPRINT Write outside" "deny" "Write" (Join-Path $Dev "x.md") $O $O "1"
	Set-Content -LiteralPath $Lock -Value "test" -Encoding ascii
	Test-Case "L1 lock: commit on develop" "deny" "Bash" "git -C `"$Dev`" commit -m x" $O $O
	Test-Case "L2 lock: commit on feature" "deny" "Bash" "git -C `"$Fea`" commit -m x" $O $O
	Remove-Item -LiteralPath $Lock

	# The git hooks, installed into the throwaway repo; the operations below really run there.
	& powershell.exe -NoProfile -ExecutionPolicy Bypass -File (Join-Path $PSScriptRoot "install_git_hooks.ps1") -RepoPath $Repo *> $null
	function Test-Git([string]$Id, [bool]$ShouldSucceed, [string[]]$GitArgs, [string]$Claude, [string]$Sprint) {
		$env:CLAUDECODE = $Claude
		$env:NGG_SPRINT = $Sprint
		$Code = Invoke-Quiet $GitArgs
		$Got = if ($Code -eq 0) { "runs" } else { "refused" }
		$Want = if ($ShouldSucceed) { "runs" } else { "refused" }
		[void]$Results.Add([pscustomobject]@{ id = $Id; expect = $Want; got = $Got; reason = "exit $Code"; value = ($GitArgs -join " ") })
	}
	$Id = @("-c", "user.email=t@example.invalid", "-c", "user.name=t")
	Test-Git "G1 sprint push refused" $false @("-C", $Fea, "push", "-q", "origin", "feature/x") "1" "1"
	Test-Git "G1b Claude push of a task branch runs" $true @("-C", $Fea, "push", "-q", "origin", "feature/x") "1" ""
	Test-Git "G1c Claude push onto main refused" $false @("-C", $Fea, "push", "-q", "origin", "feature/x:refs/heads/main") "1" ""
	Test-Git "G1d Claude delete on the remote refused" $false @("-C", $Fea, "push", "-q", "origin", ":feature/x") "1" ""
	Test-Git "G2 owner push of main runs" $true @("-C", $Fea, "push", "-q", "origin", "main") "" ""
	Test-Git "G3 sprint commit on develop refused" $false ($Id + @("-C", $Dev, "commit", "-q", "--allow-empty", "-m", "x")) "1" "1"
	Test-Git "G4 sprint branch -f develop refused" $false @("-C", $Spr, "branch", "-f", "develop", "HEAD") "1" "1"
	Test-Git "G5 sprint commit on sprint runs" $true ($Id + @("-C", $Spr, "commit", "-q", "--allow-empty", "-m", "ok")) "1" "1"
	Test-Git "G6 sprint update-ref main refused" $false @("-C", $Spr, "update-ref", "refs/heads/main", "HEAD") "1" "1"
	Set-Content -LiteralPath $Lock -Value "test" -Encoding ascii
	Test-Git "G7 lock: Claude fast-forward develop refused" $false @("-C", $Dev, "merge", "-q", "--ff-only", "sprint/t/base") "1" ""
	Test-Git "G8 lock: owner commit on develop runs" $true ($Id + @("-C", $Dev, "commit", "-q", "--allow-empty", "-m", "owner")) "" ""
	Remove-Item -LiteralPath $Lock
	Test-Git "G9 no lock: Claude commit on develop runs" $true ($Id + @("-C", $Dev, "commit", "-q", "--allow-empty", "-m", "y")) "1" ""
	Test-Git "G10 Claude push of develop runs" $true @("-C", $Dev, "push", "-q", "origin", "develop") "1" ""
	Test-Git "G11 Claude forced push over develop's commits refused" $false @("-C", $Dev, "push", "-q", "origin", "+feature/x:refs/heads/develop") "1" ""
} finally {
	$env:CLAUDECODE = $SavedClaude
	$env:NGG_SPRINT = $SavedSprint
	$env:CLAUDE_PROJECT_DIR = $SavedProject
	if (-not $Keep) { Remove-Item -LiteralPath $T -Recurse -Force -ErrorAction SilentlyContinue }
}

$Failures = @($Results | Where-Object { $_.expect -ne $_.got })
foreach ($F in $Failures) {
	Write-Host ("FAIL {0}: expected {1}, got {2} | {3} | {4}" -f $F.id, $F.expect, $F.got, $F.value, $F.reason)
}
Write-Host ("guard: {0} of {1} cases pass" -f ($Results.Count - $Failures.Count), $Results.Count)
if ($Keep) { Write-Host "kept $T" }
exit ([int]($Failures.Count -gt 0))
