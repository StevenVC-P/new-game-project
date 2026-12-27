# PreToolUse guard for Bash, PowerShell, Edit, Write, MultiEdit and NotebookEdit calls: enforces the
# git and safety rules in AGENTS.md that must never rest on an agent remembering them. Global
# settings allow Bash(*) and PowerShell(*) in auto mode, so without it nothing stops a force-push or a
# commit on main. The other layers: the permission rules in .claude/settings.json, and the repo's git
# hooks (scripts/dev/githooks: no forced, deleting or main-branch push from Claude Code; no change to
# develop/main while a sprint runs). scripts/dev/test_guard.ps1 tests all three without touching this repo.
#
# Owner sessions (the default). Merging into develop and ordinary pushes pass (owner, 2026-12-26):
#   blocked:  pushes that force, delete, skip hooks or send every branch; history rewrites (rebase,
#             filter-branch, reset --hard, commit --amend, branch -D/-f, clean -f, stash drop/clear,
#             reflog expire, worktree remove --force); pull requests; stopping Godot by name (it would
#             stop the owner's editor).
#   ask:      commit, merge, cherry-pick, revert, am or push on main or master (the owner's word);
#             pull into develop, main or master; update-ref; editing the guard or settings by shell.
# Sprint sessions (docs/sprint/README.md): a sprint lock (<git common dir>/ngg-sprint.lock, made by
#   scripts/dev/sprint.ps1), NGG_SPRINT=1, or the session's root on a sprint/* branch. On top of the above:
#   - git writes history or changes a working tree only where the branch is sprint/* or worktree-*,
#     or inside the session's .claude/worktrees; develop, main and master are never changed or checked out;
#   - no gh, remote, config, update-ref or pull; no script-launched git the guard can't read;
#   - Edit and Write only inside the sprint's worktrees, Claude's scratchpad (<temp>\claude) and this
#     repo's memory folder;
#   - the guard, settings, git hooks and lock can't be changed.
# Every session, Bash and PowerShell (token habits, owner 2026-12-13): no sleep of 10 seconds or more
#   outside run_in_background; no whole .gd/.md/.tscn/.tres file printed through the shell.
# A guard error blocks in a sprint (fail closed) and passes in an owner session.
# Everything else passes through to the normal permission flow (no output, exit 0).

$ErrorActionPreference = "Stop"
$script:AskReason = $null
$script:SprintCache = $null

function Write-Decision([string]$Decision, [string]$Reason) {
	$Out = @{ hookSpecificOutput = @{ hookEventName = "PreToolUse"; permissionDecision = $Decision; permissionDecisionReason = $Reason } }
	[Console]::Out.Write(($Out | ConvertTo-Json -Compress -Depth 4))
	exit 0
}

function Deny([string]$Reason) {
	Write-Decision "deny" "$Reason (AGENTS.md, Branches and Commits; sprints: docs/sprint/README.md). If it is really needed, record it for the owner; they can run it by hand."
}

function Ask([string]$Reason) {
	if (-not $script:AskReason) { $script:AskReason = "$Reason - this needs the owner's word (AGENTS.md, Branches and Commits)." }
}

function Invoke-Git([string]$Dir, [string[]]$GitArgs) {
	if (-not $Dir -or -not (Test-Path -LiteralPath $Dir)) { return $null }
	$Out = & git -c safe.directory=* -C $Dir @GitArgs 2>$null
	if ($LASTEXITCODE -ne 0 -or $null -eq $Out) { return $null }
	return ([string]($Out | Select-Object -First 1)).Trim()
}

function Get-Branch([string]$Dir) { return (Invoke-Git $Dir @("rev-parse", "--abbrev-ref", "HEAD")) }

function Resolve-Dir([string]$Base, [string]$Path) {
	if ([string]::IsNullOrWhiteSpace($Path)) { return $Base }
	$P = $Path.Trim()
	if ($P -match '^/([a-zA-Z])(/.*)?$') { $P = $Matches[1] + ":\" + ([string]$Matches[2]).TrimStart('/') }
	if ($P -match '^~') { $P = $env:USERPROFILE + $P.Substring(1) }
	if ($P -match '^\$env:') { return $null }
	try {
		if (-not [IO.Path]::IsPathRooted($P)) { $P = Join-Path $Base $P }
		return [IO.Path]::GetFullPath($P)
	} catch { return $null }
}

function Test-Under([string]$Path, [string]$Root) {
	if (-not $Path -or -not $Root) { return $false }
	$P = $Path.TrimEnd('\', '/').ToLowerInvariant() + "\"
	$R = ([IO.Path]::GetFullPath($Root)).TrimEnd('\', '/').ToLowerInvariant() + "\"
	return $P.StartsWith($R)
}

# What a sprint never touches, and what an owner session asks about first.
$Protected = @("develop", "main", "master")
$OwnersOwn = @("main", "master")

function Test-SprintMode {
	if ($null -ne $script:SprintCache) { return $script:SprintCache }
	$Mode = $false
	if ($env:NGG_SPRINT -eq "1") { $Mode = $true }
	elseif ((Get-Branch $ProjectDir) -like "sprint/*") { $Mode = $true }
	else {
		$Common = Invoke-Git $ProjectDir @("rev-parse", "--path-format=absolute", "--git-common-dir")
		if ($Common -and (Test-Path -LiteralPath (Join-Path $Common "ngg-sprint.lock"))) { $Mode = $true }
	}
	$script:SprintCache = $Mode
	return $Mode
}

# Where a sprint may write history: its own branches, and Claude Code's worktrees under the session root.
function Test-SprintOwned([string]$Dir, [string]$Branch) {
	if (-not $Branch -or $Protected -contains $Branch) { return $false }
	if ($Branch -like "sprint/*" -or $Branch -like "worktree-*") { return $true }
	return (Test-Under $Dir (Join-Path $ProjectDir ".claude\worktrees"))
}

# Splits a command line on unquoted && || ; | & ( ) { } and newlines into segments of tokens with
# quotes removed. Good enough to police git calls, not a full shell parser.
function Split-CommandLine([string]$Text) {
	$Segments = New-Object System.Collections.ArrayList
	$Tokens = New-Object System.Collections.ArrayList
	$Current = New-Object System.Text.StringBuilder
	$InToken = $false
	$Quote = [char]0
	foreach ($c in $Text.ToCharArray()) {
		if ($Quote -ne [char]0) {
			if ($c -eq $Quote) { $Quote = [char]0 } else { [void]$Current.Append($c) }
			continue
		}
		if ($c -eq '"' -or $c -eq "'") { $Quote = $c; $InToken = $true; continue }
		$IsSeparator = ";|&(){}`n`r".IndexOf($c) -ge 0
		if ($IsSeparator -or [char]::IsWhiteSpace($c)) {
			if ($InToken) { [void]$Tokens.Add($Current.ToString()); [void]$Current.Clear(); $InToken = $false }
			if ($IsSeparator -and $Tokens.Count -gt 0) { [void]$Segments.Add(@($Tokens.ToArray())); $Tokens.Clear() }
			continue
		}
		[void]$Current.Append($c)
		$InToken = $true
	}
	if ($InToken) { [void]$Tokens.Add($Current.ToString()) }
	if ($Tokens.Count -gt 0) { [void]$Segments.Add(@($Tokens.ToArray())) }
	return , $Segments
}

$Wrappers = @("env", "command", "exec", "nohup", "time", "nice", "xargs", "sudo", "then", "do", "else", "elif", "if", "while", "until", "!", "call", "timeout")
$ShellNames = @("sh", "bash", "zsh", "dash", "powershell", "powershell.exe", "pwsh", "pwsh.exe", "cmd", "cmd.exe")
$CdNames = @("cd", "chdir", "pushd", "set-location", "sl", "push-location")
$GuardFiles = '(?i)\.claude[\\/]+(hooks[\\/]|settings(\.local)?\.json)|\.git[\\/]+(hooks|config\b)|scripts[\\/]+dev[\\/]+githooks|ngg-sprint\.lock|core\.hookspath'
$Mutating = '(?i)\b(rm|del|erase|rmdir|rd|remove-item|ri|mv|move|move-item|mi|cp|copy|copy-item|cpi|set-content|add-content|out-file|new-item|ni|rename-item|rni|clear-content|tee|tee-object|truncate|attrib|icacls|takeown|chmod|ln)\b|\bsed\s+-i|\bgit\s+(checkout|restore|rm|mv|apply|stash|config)\b|>>?\s*["'']?[^\s"'']*(\.claude[\\/]+(hooks|settings)|\.git[\\/]+(hooks|config)|ngg-sprint\.lock)'
$KillNames = @("stop-process", "spps", "kill", "taskkill", "taskkill.exe", "pkill", "killall")

# Checks one command line, recursing into sh -c, iex, $(...) and backticks. $Dir follows cd.
function Test-Command([string]$Text, [string]$Dir, [int]$Depth) {
	if ($Depth -gt 4 -or [string]::IsNullOrWhiteSpace($Text)) { return }
	if ($Text -match $GuardFiles -and $Text -match $Mutating) {
		if (Test-SprintMode) { Deny "Blocked in a sprint: this changes the guard, the settings, the git hooks or the sprint lock" }
		Ask "Changing the guard, the settings or the git hooks"
	}
	if ((Test-SprintMode) -and ($Text -match '(?i)sprint\.ps1\b[^;|&]*\b(end|start)\b' -or $Text -match '(?i)install_git_hooks\.ps1\b[^;|&]*-uninstall')) {
		Deny "Blocked in a sprint: starting or ending a sprint, or removing the git hooks, is the owner's step"
	}
	if ((Test-SprintMode) -and $Text -match '(?i)app_userdata[\\/]+new game project' -and $Text -match $Mutating) {
		Deny "Blocked in a sprint: the owner's saves and settings folder is read-only to agents (copy saves into the temp folder by reading them)"
	}
	foreach ($Inner in [regex]::Matches($Text, '\$\(([^()]*)\)')) { Test-Command $Inner.Groups[1].Value $Dir ($Depth + 1) }
	if ($Tool -eq "Bash") { foreach ($Inner in [regex]::Matches($Text, '`([^`]*)`')) { Test-Command $Inner.Groups[1].Value $Dir ($Depth + 1) } }

	foreach ($Segment in (Split-CommandLine $Text)) {
		$Tokens = @($Segment)
		$i = 0
		while ($i -lt $Tokens.Count -and ($Tokens[$i] -match '^[A-Za-z_][A-Za-z0-9_]*=' -or $Wrappers -contains $Tokens[$i].ToLowerInvariant())) {
			$Wrapper = $Tokens[$i].ToLowerInvariant()
			$i++
			while ($i -lt $Tokens.Count -and ($Tokens[$i] -like "-*" -or ($Wrapper -eq "timeout" -and $Tokens[$i] -match '^\d'))) { $i++ }
		}
		if ($i -ge $Tokens.Count) { continue }
		$Head = $Tokens[$i]
		$HeadName = ($Head -split '[\\/]')[-1].ToLowerInvariant()
		$Rest = @()
		if ($i + 1 -lt $Tokens.Count) { $Rest = $Tokens[($i + 1)..($Tokens.Count - 1)] }

		if ($KillNames -contains $HeadName -and $Text -match '(?i)godot') {
			Deny "Blocked: stopping Godot by name or by a name lookup would also stop the owner's editor or game; stop the process id your own run recorded"
		}
		if ($CdNames -contains $HeadName) {
			$Target = @($Rest | Where-Object { $_ -notlike "-*" }) | Select-Object -First 1
			if ($Target -and $Target -ne "-") { $New = Resolve-Dir $Dir $Target; if ($New) { $Dir = $New } }
			continue
		}
		if ($ShellNames -contains $HeadName) {
			for ($k = 0; $k -lt $Rest.Count; $k++) {
				$Flag = $Rest[$k].ToLowerInvariant()
				if ($Flag -in @("-encodedcommand", "-enc", "-e", "-ec")) {
					if (Test-SprintMode) { Deny "Blocked in a sprint: an encoded command can't be checked; run it plainly" }
				}
				if ($Flag -in @("-c", "-command", "/c", "/k", "-lc")) {
					if ($k + 1 -lt $Rest.Count) { Test-Command (($Rest[($k + 1)..($Rest.Count - 1)]) -join " ") $Dir ($Depth + 1) }
					break
				}
			}
			continue
		}
		if ($HeadName -in @("invoke-expression", "iex")) { Test-Command ($Rest -join " ") $Dir ($Depth + 1); continue }
		if ($HeadName -in @("start-process", "saps", "start")) {
			if ((Test-SprintMode) -and (($Rest -join " ") -match '(?i)(^|[\\/\s])(git|gh)(\.exe)?(\s|$)')) {
				Deny "Blocked in a sprint: run git and gh directly, not through Start-Process, so the guard can check them"
			}
			continue
		}
		if ($HeadName -match '^gh(\.exe)?$') { Test-Gh $Rest; continue }
		if ($HeadName -match '^git(\.exe)?$') { Test-Git $Rest $Dir }
	}
}

function Test-Gh([string[]]$GhArgs) {
	if (Test-SprintMode) { Deny "Blocked in a sprint: the sprint never talks to GitHub" }
	$Text = " " + ($GhArgs -join " ") + " "
	if ($Text -match '\spr\s+(create|merge|new)\s') { Deny "Blocked: pull requests are not part of this project's workflow (local merges on the owner's word)" }
	if ($Text -match '\s(repo\s+(delete|rename|archive|edit)|release\s+(create|delete|edit))\s') { Ask "gh $($GhArgs[0]) $($GhArgs[1])" }
	if ($Text -match '\sapi\s' -and $Text -match '\s(-X|--method)\s*(POST|PUT|PATCH|DELETE)|\s(-f|-F|--field|--raw-field|--input)\s') { Ask "gh api with a write method" }
}

function Test-Git([string[]]$GitArgs, [string]$Dir) {
	$Sprint = Test-SprintMode
	$k = 0
	while ($k -lt $GitArgs.Count) {
		$Word = $GitArgs[$k]
		if ($Word -ceq "-C" -or $Word -ceq "-c") {
			if ($k + 1 -ge $GitArgs.Count) {
				# A path or setting the splitter cut off, e.g. git -C (Resolve-Path x) commit.
				if ($Sprint) { Deny "Blocked in a sprint: git $Word without a literal value can't be checked; write the path or setting out" }
				Ask "git $Word without a literal value"
				return
			}
		}
		if ($Word -ceq "-C") { $New = Resolve-Dir $Dir $GitArgs[$k + 1]; $Dir = $New; $k += 2; continue }
		if ($Word -ceq "-c") {
			if ($Sprint -and $GitArgs[$k + 1] -match '(?i)^(core\.hookspath|alias\.|remote\.|url\.|include)') { Deny "Blocked in a sprint: git -c $($GitArgs[$k + 1]) changes hooks, aliases or remotes" }
			$k += 2; continue
		}
		if ($Word -match '^--(git-dir|work-tree|config-env)') {
			if ($Sprint) { Deny "Blocked in a sprint: use git -C <worktree> instead of $Word" }
			if ($Word -notmatch '=') { $k++ }
			$k++; continue
		}
		if ($Word -like "-*") { $k++; continue }
		break
	}
	if ($k -ge $GitArgs.Count) { return }
	$Sub = $GitArgs[$k].ToLowerInvariant()
	$SubArgs = @()
	if ($k + 1 -lt $GitArgs.Count) { $SubArgs = $GitArgs[($k + 1)..($GitArgs.Count - 1)] }
	$Text = " " + ($SubArgs -join " ") + " "
	$Positional = @($SubArgs | Where-Object { $_ -notlike "-*" })
	if (-not $Dir) {
		if ($Sprint -and $Sub -notin @("status", "log", "diff", "show", "branch", "rev-parse", "worktree", "ls-files", "grep", "blame", "describe", "shortlog", "show-ref", "cat-file", "fetch", "tag")) {
			Deny "Blocked in a sprint: can't tell which worktree 'git $Sub' runs in; use git -C <path>"
		}
		return
	}
	$Branch = Get-Branch $Dir

	switch ($Sub) {
		"push" {
			# Ordinary pushes of develop and task branches are Claude's to make (owner, 2026-12-26).
			if ($Sprint) { Deny "Blocked in a sprint: git push" }
			if ($Text -cmatch '\s(-\w*f\w*|--force\S*|-\w*d\w*|--delete|--mirror|--prune|--all|--branches|--no-verify)(\s|=)') { Deny "Blocked: a push that forces, deletes, skips the hooks or sends every branch" }
			$Refs = @($Positional | Select-Object -Skip 1)
			if ($Refs.Count -eq 0) { $Refs = @($Branch) }
			foreach ($Ref in $Refs) {
				if ($Ref -match '^\+' -or $Ref -match '^:') { Deny "Blocked: a push that forces or deletes ('$Ref')" }
				$To = ([string]$Ref -split ':')[-1] -replace '^refs/heads/', ''
				if ($To -in @("HEAD", "@")) { $To = $Branch }
				if (-not $To -or $OwnersOwn -contains $To) { Ask "git push to '$To'" }
			}
		}
		"rebase" { Deny "Blocked: rebase rewrites history" }
		{ $_ -in @("filter-branch", "filter-repo", "replace") } { Deny "Blocked: history rewrite (git $Sub)" }
		"clean" { if ($Text -match '\s(-\w*f|--force)') { Deny "Blocked: git clean -f deletes untracked files" } }
		"reflog" { if ($Text -match '\s(expire|delete)\s') { Deny "Blocked: git reflog $($Matches[1]) destroys recovery points" } }
		"gc" { if ($Text -match '--prune=(now|all)') { Deny "Blocked: git gc --prune=now destroys recovery points" } }
		"stash" { if ($Text -match '\s(drop|clear)\s') { Deny "Blocked: git stash $($Matches[1]) deletes saved work" } }
		"reset" { if ($Text -match '\s--(hard|merge|keep)\s') { Deny "Blocked: git reset --$($Matches[1])" } }
		"commit" {
			if ($Text -match '\s--amend\s') { Deny "Blocked: amending rewrites history" }
			if ($Sprint -and $Text -match '\s(--no-verify|-n)\s') { Deny "Blocked in a sprint: --no-verify skips the repo's git hooks" }
		}
		"branch" {
			if ($Text -cmatch '\s(-D|-f|--force|-M|-C)\s' -or $Text -match '--delete\s+--force|--force\s+--delete') { Deny "Blocked: force-deleting, force-moving or overwriting a branch" }
			if ($Sprint -and $Text -match '\s(-d|--delete|-m|--move|-c|--copy|-u|--set-upstream-to|--unset-upstream)(\s|=)') {
				foreach ($Name in $Positional) { if ($Protected -contains $Name) { Deny "Blocked in a sprint: '$Name' is never changed" } }
			}
		}
		"worktree" {
			if ($Text -match '\sremove\s' -and $Text -match '\s(-f|--force)\s') { Deny "Blocked: git worktree remove --force discards a worktree's changes" }
			if ($Text -match '\sremove\s') {
				$Common = Invoke-Git $Dir @("rev-parse", "--path-format=absolute", "--git-common-dir")
				$MainFolder = if ($Common) { Split-Path -Parent $Common } else { $null }
				foreach ($Name in ($Positional | Select-Object -Skip 1)) {
					$Target = Resolve-Dir $Dir $Name
					if ($MainFolder -and $Target -and ($Target.TrimEnd('\') -ieq ([IO.Path]::GetFullPath($MainFolder)).TrimEnd('\'))) { Deny "Blocked: the main folder is the owner's playtest checkout" }
				}
			}
			if ($Sprint -and $Text -match '\sadd\s' -and $Text -notmatch '\s--detach\s') {
				if ($Text -cmatch '\s-B\s') { Deny "Blocked: git worktree add -B resets a branch" }
				$NewBranch = $null
				for ($j = 0; $j -lt $SubArgs.Count - 1; $j++) { if ($SubArgs[$j] -ceq "-b") { $NewBranch = $SubArgs[$j + 1] } }
				if ($NewBranch) {
					if ($NewBranch -notlike "sprint/*") { Deny "Blocked in a sprint: new branches are sprint/<name>/<task>" }
				} else {
					$Existing = @($Positional | Select-Object -Skip 2) | Select-Object -First 1
					if ($Existing -and $Existing -notlike "sprint/*" -and $Existing -notlike "worktree-*") {
						Deny "Blocked in a sprint: checking out '$Existing' in a new worktree; use --detach for a fixed-commit copy, or -b sprint/<name>/<task>"
					}
				}
			}
		}
		{ $_ -in @("update-ref", "symbolic-ref") } {
			if ($Sub -eq "symbolic-ref" -and $Positional.Count -lt 2 -and $Text -notmatch '\s(-d|--delete)\s') { return }
			if ($Sprint) { Deny "Blocked in a sprint: git $Sub writes refs directly" }
			Ask "git $Sub"
		}
		{ $_ -in @("config", "remote", "notes") } {
			if (-not $Sprint) { return }
			if ($Sub -eq "config") {
				if ($Text -match '\s(--get|--get-all|--get-regexp|--list|-l|--show-origin|--show-scope|--name-only)\s' -or ($Positional.Count -le 1 -and $Text -notmatch '\s(--unset|--unset-all|--add|--replace-all|--edit|-e|--rename-section|--remove-section)\s')) { return }
				Deny "Blocked in a sprint: git config changes"
			}
			if ($Sub -eq "remote" -and ($Positional.Count -eq 0 -or $Positional[0] -in @("show", "get-url"))) { return }
			Deny "Blocked in a sprint: git $Sub changes"
		}
		"fetch" { if ($Sprint -and (@($Positional | Where-Object { $_ -match ':' }).Count -gt 0)) { Deny "Blocked in a sprint: fetching into local branches" } }
		"pull" {
			if ($Sprint) { Deny "Blocked in a sprint: no pulls (the sprint works locally)" }
			if ($Protected -contains $Branch -or -not $Branch) { Ask "git pull into '$Branch'" }
		}
		{ $_ -in @("checkout", "switch") } {
			if (-not $Sprint) { return }
			if (-not (Test-SprintOwned $Dir $Branch)) { Deny "Blocked in a sprint: git $Sub in a worktree that isn't the sprint's ('$Branch' at $Dir)" }
			if ($Text -match '\s--detach\s') { return }
			$NewBranch = $null
			for ($j = 0; $j -lt $SubArgs.Count - 1; $j++) { if ($SubArgs[$j] -cin @("-b", "-B", "-c", "-C")) { $NewBranch = $SubArgs[$j + 1] } }
			if ($NewBranch) {
				if ($NewBranch -notlike "sprint/*") { Deny "Blocked in a sprint: new branches are sprint/<name>/<task>" }
				return
			}
			# "checkout <tree-ish> -- <paths>" restores files in this (sprint-owned) worktree.
			$Dashes = [array]::IndexOf([string[]]$SubArgs, "--")
			if ($Dashes -ge 0 -and $Dashes -lt $SubArgs.Count - 1) { return }
			$BeforeDashes = @()
			foreach ($Word in $SubArgs) { if ($Word -eq "--") { break }; if ($Word -notlike "-*") { $BeforeDashes += $Word } }
			foreach ($Name in $BeforeDashes) {
				if ($Protected -contains $Name) { Deny "Blocked in a sprint: '$Name' is never checked out by the sprint (use --detach for a read-only copy)" }
				if ((Invoke-Git $Dir @("show-ref", "--verify", "refs/heads/$Name")) -and $Name -notlike "sprint/*" -and $Name -notlike "worktree-*") {
					Deny "Blocked in a sprint: switching to '$Name', which isn't a sprint branch (use --detach for a read-only copy)"
				}
			}
		}
		{ $_ -in @("commit", "merge", "cherry-pick", "revert", "am", "restore", "apply", "rm", "mv", "stash", "reset", "clean") } { }
	}

	# History and working-tree writes: by branch.
	if ($Sub -in @("commit", "merge", "cherry-pick", "revert", "am", "restore", "apply", "rm", "mv", "stash", "reset", "clean")) {
		if ($Sub -eq "apply" -and $Text -notmatch '\s(--index|--cached|-3|--3way)\s' -and $Text -match '\s(--check|--stat|--numstat|--summary)\s') { return }
		if ($Sprint) {
			if (-not (Test-SprintOwned $Dir $Branch)) { Deny "Blocked in a sprint: 'git $Sub' on '$Branch' at $Dir; the sprint writes only on sprint/* branches and its own worktrees" }
		} elseif ($Sub -in @("commit", "merge", "cherry-pick", "revert", "am")) {
			if (-not $Branch) { Ask "git $Sub where the branch can't be read ($Dir)" }
			elseif ($OwnersOwn -contains $Branch) { Ask "git $Sub on $Branch" }
		}
	}
}

# Token habits (owner, 2026-12-13: "more development per token"). Each tool call re-reads the
# caller's whole context, so two habits cost far more than they look: waiting by sleep-and-check
# (about 1,200 calls in the 2026-11-27 sprint) and printing whole source files into the context.
function Deny-Habit([string]$Reason) {
	Write-Decision "deny" "$Reason (the owner's call, 2026-12-13: more development per token; .claude/rules/tokens.md)."
}

function Test-TokenHabits([string]$Text, [bool]$Background) {
	if (-not $Background) {
		foreach ($M in [regex]::Matches($Text, '(?i)\b(start-sleep|sleep)\b(\s+-(seconds|s|milliseconds|ms)\b)?\s+(\d+(\.\d+)?)')) {
			$Seconds = [double]$M.Groups[4].Value
			if ($M.Groups[3].Value -match '^(?i)(milliseconds|ms)$') { $Seconds = $Seconds / 1000 }
			if ($Seconds -ge 10) {
				Deny-Habit "Blocked: waiting by sleeping in a call. Start the long job with run_in_background and wait for its completion notice; to wait for a condition, run the wait loop itself with run_in_background"
			}
		}
	}
	# A source or doc file printed whole: no limit, no pipe, no redirect (a heredoc writing a file is fine).
	foreach ($Segment in ($Text -split '[;&\n]')) {
		if ($Segment -match '\||>|<<') { continue }
		if ($Segment -match '(?i)^\s*(get-content|gc|cat|type)\s+.*\.(gd|md|tscn|tres)\b' -and $Segment -notmatch '(?i)-(totalcount|tail|head|first|last)\b') {
			Deny-Habit "Blocked: printing a whole source or doc file through the shell. Use Read with offset and limit, or Grep for the lines you need"
		}
	}
}

try {
	$Payload = [Console]::In.ReadToEnd() | ConvertFrom-Json
} catch {
	exit 0  # Not a payload we understand: never block on a parse failure.
}
$Tool = [string]$Payload.tool_name
$ProjectDir = if ($env:CLAUDE_PROJECT_DIR) { $env:CLAUDE_PROJECT_DIR } elseif ($Payload.cwd) { [string]$Payload.cwd } else { (Get-Location).Path }
$Cwd = if ($Payload.cwd) { [string]$Payload.cwd } else { $ProjectDir }

try {
	if ($Tool -in @("Edit", "Write", "MultiEdit", "NotebookEdit")) {
		$Path = [string]$Payload.tool_input.file_path
		if (-not $Path) { $Path = [string]$Payload.tool_input.notebook_path }
		if (-not $Path -or -not (Test-SprintMode)) { exit 0 }
		$Full = Resolve-Dir $Cwd $Path
		if (-not $Full) { Deny "Blocked in a sprint: can't resolve the path $Path" }
		if ($Full -match $GuardFiles) { Deny "Blocked in a sprint: $Path is part of the guard (hooks, settings, git hooks, lock)" }
		$Roots = @($ProjectDir, (Join-Path ([IO.Path]::GetTempPath()) "claude"), (Join-Path $env:USERPROFILE ".claude\plans"))
		$Parent = Split-Path -Parent ([IO.Path]::GetFullPath($ProjectDir))
		$Leaf = Split-Path -Leaf ([IO.Path]::GetFullPath($ProjectDir))
		$Roots += @(Get-ChildItem -LiteralPath $Parent -Directory -Filter "$Leaf-*" -ErrorAction SilentlyContinue | ForEach-Object { $_.FullName })
		$Allowed = $false
		foreach ($Root in $Roots) { if ($Root -and (Test-Under $Full $Root)) { $Allowed = $true } }
		$Common = Invoke-Git $ProjectDir @("rev-parse", "--path-format=absolute", "--git-common-dir")
		if ($Common) {
			$MainLeaf = Split-Path -Leaf (Split-Path -Parent $Common)
			if ($Full -match ('(?i)\\\.claude\\projects\\[^\\]*' + [regex]::Escape($MainLeaf) + '\\memory\\')) { $Allowed = $true }
		}
		if (-not $Allowed) { Deny "Blocked in a sprint: $Path is outside the sprint's worktrees ($ProjectDir and $Leaf-*), Claude's scratchpad (<temp>\claude) and this repo's memory folder" }
		exit 0
	}
	if ($Tool -notin @("Bash", "PowerShell")) { exit 0 }
	Test-TokenHabits ([string]$Payload.tool_input.command) ([bool]$Payload.tool_input.run_in_background)
	Test-Command ([string]$Payload.tool_input.command) $Cwd 0
} catch {
	$Failure = $_.Exception.Message
	$InSprint = $script:SprintCache
	if ($null -eq $InSprint) { try { $InSprint = Test-SprintMode } catch { $InSprint = ($env:NGG_SPRINT -eq "1") } }
	if ($InSprint) { Deny "Blocked in a sprint: the guard failed on this command ($Failure); simplify it or run git with -C <path>" }
	exit 0
}
if ($script:AskReason) { Write-Decision "ask" $script:AskReason }
exit 0
