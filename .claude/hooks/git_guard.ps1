# PreToolUse guard for Bash and PowerShell calls: enforces the git rules in AGENTS.md that must
# never rest on an agent remembering them. Global settings allow Bash(*) and PowerShell(*) in auto
# mode, so without this nothing stops a force-push or a commit on main.
#
# Blocks: force-push, any push to main/master, reset --hard, rebase, clean -f, history rewrites,
# and commit/merge/cherry-pick/revert while the working tree's branch is main/master, except a merge
# whose message says "owner approved" (the repo's convention for the owner's merge word).
# Everything else passes through to the normal permission flow (no output, exit 0).
# The owner can still do any of these by hand; an agent asks them first.

$ErrorActionPreference = "Stop"

function Deny([string]$Reason) {
	$Out = @{ hookSpecificOutput = @{
		hookEventName = "PreToolUse"
		permissionDecision = "deny"
		permissionDecisionReason = "$Reason (AGENTS.md, Branches and Commits). Ask the owner; they can run it by hand."
	} }
	[Console]::Out.Write(($Out | ConvertTo-Json -Compress -Depth 4))
	exit 0
}

try {
	$Payload = [Console]::In.ReadToEnd() | ConvertFrom-Json
} catch {
	exit 0  # Not a payload we understand: never block on a parse failure.
}
$Command = [string]$Payload.tool_input.command
if ($Command -notmatch '\bgit\b') { exit 0 }

# One command line can chain several git calls; check each segment on its own.
foreach ($Segment in ($Command -split '&&|\|\||;|\r?\n|\|')) {
	if ($Segment -notmatch '\bgit\b') { continue }
	# Drop global options (-c key=value, -C path, --git-dir=...) so the subcommand comes first.
	$Rest = ($Segment -replace '^.*?\bgit\b', '')
	$TargetDir = $null
	if ($Rest -match '\s-C\s+("[^"]*"|''[^'']*''|\S+)') { $TargetDir = $Matches[1].Trim('"', "'") }
	$Rest = $Rest -replace '\s-c\s+("[^"]*"|''[^'']*''|\S+)', ' ' -replace '\s-C\s+("[^"]*"|''[^'']*''|\S+)', ' ' -replace '\s--(git-dir|work-tree)(=|\s+)\S+', ' '
	$Words = @($Rest.Trim() -split '\s+' | Where-Object { $_ -ne '' })
	if ($Words.Count -eq 0) { continue }
	$Sub = $Words[0]
	$SubArgs = if ($Words.Count -gt 1) { $Words[1..($Words.Count - 1)] } else { @() }
	$ArgText = ' ' + ($SubArgs -join ' ') + ' '

	switch ($Sub) {
		'push' {
			if ($ArgText -match '\s(--force|--force-with-lease|-f|--mirror|--delete|-d)(\s|=)' -or $ArgText -match '\s\+\S') {
				Deny "Blocked: force or destructive push"
			}
			if ($ArgText -match '(\s|:|/)(main|master)(\s|$)') {
				Deny "Blocked: pushing to main/master needs the owner's review"
			}
		}
		'reset' { if ($ArgText -match '\s--(hard|merge|keep)\s') { Deny "Blocked: git reset $($Matches[1])" } }
		'rebase' { Deny "Blocked: rebase rewrites history" }
		'filter-branch' { Deny "Blocked: history rewrite" }
		'filter-repo' { Deny "Blocked: history rewrite" }
		'clean' { if ($ArgText -match '\s-\w*f') { Deny "Blocked: git clean -f deletes untracked files" } }
		'branch' { if ($ArgText -cmatch '\s(-D|--delete\s+--force|--force\s+--delete)\s') { Deny "Blocked: force-deleting a branch" } }
		{ $_ -in 'commit', 'merge', 'cherry-pick', 'revert', 'am' } {
			if ($Sub -eq 'commit' -and $ArgText -match '\s--amend\s') { Deny "Blocked: amending rewrites history" }
			$Dir = if ($TargetDir) { $TargetDir } elseif ($Payload.cwd) { [string]$Payload.cwd } else { (Get-Location).Path }
			$Branch = (& git -c "safe.directory=*" -C $Dir rev-parse --abbrev-ref HEAD 2>$null)
			# The owner's word to merge develop into main is recorded in the merge message (AGENTS.md).
			$OwnerMerge = $Sub -eq 'merge' -and $Segment -match 'owner approved'
			if ($Branch -in 'main', 'master' -and -not $OwnerMerge) {
				Deny "Blocked: '$Sub' on $Branch; work on a branch from develop"
			}
		}
	}
}
exit 0
