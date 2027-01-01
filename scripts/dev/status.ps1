param(
	# Run as the SessionStart hook: read the hook's JSON, and in a sprint export NGG_SPRINT=1 (and a
	# dead push URL) into CLAUDE_ENV_FILE for the session's shell commands.
	[switch]$Hook,
	[switch]$Json
)

# Where this session stands, in a few lines: worktree and branch, owner or sprint mode, uncommitted
# files, commits ahead of develop, Godot processes in use, the last gate, and the sprint board's
# resume lines. The SessionStart hook prints it at every start, resume and compaction, so a new or
# compacted session doesn't have to rediscover it.
#   .\scripts\dev\status.ps1

$ErrorActionPreference = "SilentlyContinue"
. (Join-Path $PSScriptRoot "godot_common.ps1")
$Root = Get-NggProjectRoot
$Source = "manual"
if ($Hook -and [Console]::IsInputRedirected) {
	try { $Source = ([Console]::In.ReadToEnd() | ConvertFrom-Json).source } catch { $Source = "startup" }
}
function Invoke-Git([string[]]$GitArgs) { $Out = & git -c safe.directory=* -C $Root @GitArgs 2>$null; return $Out }

$Branch = [string](Invoke-Git @("rev-parse", "--abbrev-ref", "HEAD"))
$Common = [string](Invoke-Git @("rev-parse", "--path-format=absolute", "--git-common-dir"))
$LockFile = if ($Common) { Join-Path $Common.Trim() "ngg-sprint.lock" } else { "" }
$Lock = $null
if ($LockFile -and (Test-Path -LiteralPath $LockFile)) { try { $Lock = Get-Content -LiteralPath $LockFile -Raw | ConvertFrom-Json } catch { $Lock = @{ name = "?" } } }
$Sprint = ($env:NGG_SPRINT -eq "1") -or ($Branch -like "sprint/*") -or ($null -ne $Lock)
$Dirty = @(Invoke-Git @("status", "--porcelain")).Count
$Ahead = [string](Invoke-Git @("rev-list", "--count", "develop..HEAD"))
$Worktrees = @(Invoke-Git @("worktree", "list", "--porcelain") | Where-Object { $_ -like "worktree *" }).Count
$Godot = Get-GodotCount
$Limit = Get-GodotLimit

$Gate = $null
$GateFile = Join-Path $Root "test-logs/last_gate.json"
if (Test-Path -LiteralPath $GateFile) { try { $Gate = Get-Content -LiteralPath $GateFile -Raw | ConvertFrom-Json } catch { } }
$Board = @()
$BoardFile = Join-Path $Root "docs/sprint/BOARD.md"
if ($Sprint -and (Test-Path -LiteralPath $BoardFile)) {
	$Board = @(Select-String -LiteralPath $BoardFile -Pattern '^\s*-\s*\*\*(Now|Next|Waiting on the owner|Running):?\*\*:?\s*(.*)$' | ForEach-Object {
		$Text = $_.Matches[0].Groups[2].Value.Trim()
		if ($Text.Length -gt 170) { $Text = $Text.Substring(0, 167) + "..." }
		"$($_.Matches[0].Groups[1].Value): $Text"
	})
}
$Handoff = ""
$HandoffFile = Join-Path $Root "docs/HANDOFF.md"
if (Test-Path -LiteralPath $HandoffFile) {
	$Found = Select-String -LiteralPath $HandoffFile -Pattern '\*(?:Last updated:|Updated) ([^.*]+)' | Select-Object -First 1
	if ($Found) { $Handoff = $Found.Matches[0].Groups[1].Value.Trim() }
}

# docs/BACKLOG.md: its counts, and the first rows nobody has taken (faults, then gaps, then measures; ideas wait).
$Backlog = ""
$BacklogFile = Join-Path $Root "docs/BACKLOG.md"
if (Test-Path -LiteralPath $BacklogFile) {
	$Rows = @(Select-String -LiteralPath $BacklogFile -Encoding UTF8 -Pattern '^\| ([FGMIO])(\d+) \| ([^|]+) \| ([^|]+)' | ForEach-Object {
			$Groups = $_.Matches[0].Groups
			$Title = if ($Groups[4].Value -match '\*\*(.+?)\*\*') { $Matches[1] } else { $Groups[4].Value }
			[pscustomobject]@{ Kind = $Groups[1].Value; Id = $Groups[1].Value + $Groups[2].Value; Status = $Groups[3].Value.Trim(); Title = $Title.Trim(" ,.:?") }
		})
	$Counts = foreach ($Kind in @(@("F", "faults"), @("G", "gaps"), @("M", "measures"), @("I", "ideas"))) {
		"$(@($Rows | Where-Object { $_.Kind -eq $Kind[0] }).Count) $($Kind[1])"
	}
	$First = @($Rows | Where-Object { $_.Status -eq "open" -and "FGM".Contains($_.Kind) } | Select-Object -First 3 | ForEach-Object {
			$Text = if ($_.Title.Length -gt 60) { $_.Title.Substring(0, 57) + "..." } else { $_.Title }
			"$($_.Id) $Text"
		})
	$Backlog = "$($Counts -join ', ') | first open: $($First -join '; ')"
}

if ($Json) {
	[ordered]@{ root = $Root; branch = $Branch; sprint = $Sprint; lock = $Lock; uncommitted = $Dirty; ahead_of_develop = $Ahead
		worktrees = $Worktrees; godot = $Godot; godot_limit = $Limit; last_gate = $Gate; board = $Board; handoff_updated = $Handoff; backlog = $Backlog } | ConvertTo-Json -Depth 5
	exit 0
}

$Leaf = Split-Path -Leaf $Root
$Lines = @()
if ($Sprint) {
	$Why = if ($Lock) { "lock: sprint $($Lock.name)" } elseif ($env:NGG_SPRINT -eq "1") { "NGG_SPRINT=1" } else { "sprint branch" }
	$Lines += "[ngg] $Leaf on $Branch | SPRINT MODE ($Why): history only on sprint/* branches; never develop/main; no push, PRs or remotes (docs/sprint/README.md)"
} else {
	$Lines += "[ngg] $Leaf on $Branch | owner session (develop: merge on a green gate, and push; main is the owner's)"
}
$Lines += "[ngg] $Dirty uncommitted | $Ahead commits ahead of develop | $Worktrees worktrees | Godot $Godot of $Limit in use"
if ($Gate) {
	$Partial = if ($Gate.partial) { " (partial: $($Gate.filter))" } else { "" }
	$Lines += "[ngg] last gate here: validate $($Gate.validate), $($Gate.passed) of $($Gate.total) tests pass$Partial at $($Gate.commit) ($($Gate.time))"
} else {
	$Lines += "[ngg] no gate recorded in this worktree (scripts/dev/gate.ps1)"
}
if ($Backlog) { $Lines += "[ngg] backlog (docs/BACKLOG.md): $Backlog" }
foreach ($Item in $Board) { $Lines += "[ngg] board $Item" }
if ($Sprint) {
	$Lines += "[ngg] director: /sprint-loop resume (state in docs/sprint/BOARD.md)"
	if ($Source -eq "compact") { $Lines += "[ngg] context was just compacted: re-read BOARD's 'Resume here' and reload /sprint-loop before acting" }
} else {
	$Lines += "[ngg] status and open decisions: docs/HANDOFF.md (updated $Handoff)"
}
$Lines | ForEach-Object { Write-Output $_ }

if ($Hook -and $Sprint -and $env:CLAUDE_ENV_FILE) {
	Add-Content -LiteralPath $env:CLAUDE_ENV_FILE -Value @(
		"export NGG_SPRINT=1",
		"export GIT_CONFIG_COUNT=1",
		"export GIT_CONFIG_KEY_0=remote.origin.pushurl",
		"export GIT_CONFIG_VALUE_0=no-push://sprint-sessions-never-push"
	) -Encoding ascii
}
exit 0
