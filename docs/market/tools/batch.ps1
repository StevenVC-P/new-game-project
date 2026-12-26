param([int]$MaxParallel = 4, [string]$OutDir = "test-logs/market", [string]$Only = "", [int]$Years = 6, [int]$Starts = 3, [int]$From = 0, [string]$ArmList = "BASE,M1,M2", [string]$Extra = "")
# The family market's matched measure (docs/market/MARKET_MEASURE.md). Three arms on the same towns:
#   BASE  the build's defaults (SprintDefaults on, as the playtest plays)
#   M1    + family_market (families reckon every good over their horizon; no price capped)
#   M2    + family_market, market_work (work choice reads market prices)
#   M1W   + family_market, market_worth (C1: no workshop uses inputs worth more than its goods)
#   M2W   + family_market, market_work, market_worth
#   M2C   + family_market, market_work, market_worth, community_market (C1b: the community's store at market)
#   M2CP  + M2C and community_inputs_paid (C1b's workshops-pay half: workshops buy the community's inputs)
#   M2CB  + M2C and community_buys (C1e: the community keeps a season of wood ahead from sale)
#   BASEW2, M2CW2, M2CBW2: BASE, M2C, M2CB with W2 on from the start (community_buys_wood, a stand-in player's choice)
#   M2R, M2RW2: M2CB, M2CBW2 with market_review (C1f: dear prices prompt a review of work; stale ones don't count)
# -ArmList picks which (default BASE,M1,M2). -From is the first start (fresh towns: -From 3).
# Five site kinds x starts 0..Starts-1, natural growth (no arrivals stressor), the growth stand-in.
# Waits for a free Godot slot (4 at most on the machine), skips jobs whose .done file exists, and
# writes progress.txt. Run from the worktree root, after an import pass.
$ErrorActionPreference = "Stop"
$Root = (Get-Location).Path
. (Join-Path $Root "scripts\dev\godot_common.ps1")
$env:NGG_QUIET_LOGS = "1"
$Godot = Resolve-GodotBin $Root
New-Item -ItemType Directory -Force -Path $OutDir | Out-Null
$all = [ordered]@{ "BASE" = ""; "M1" = "family_market"; "M2" = "family_market,market_work"; "M1W" = "family_market,market_worth"; "M2W" = "family_market,market_work,market_worth"; "M2C" = "family_market,market_work,market_worth,community_market"; "M2CP" = "family_market,market_work,market_worth,community_market,community_inputs_paid"; "M2CB" = "family_market,market_work,market_worth,community_market,community_buys"; "BASEW2" = "community_buys_wood"; "M2CW2" = "family_market,market_work,market_worth,community_market,community_buys_wood"; "M2CBW2" = "family_market,market_work,market_worth,community_market,community_buys,community_buys_wood"; "M2R" = "family_market,market_work,market_worth,community_market,community_buys,market_review"; "M2RW2" = "family_market,market_work,market_worth,community_market,community_buys,market_review,community_buys_wood" }
$arms = [ordered]@{}
foreach ($a in $ArmList.Split(",")) { $arms[$a] = $all[$a] }
$jobs = @()
foreach ($env_name in @("balanced", "forested", "fertile_valley", "marginal", "rocky_highland")) {
  foreach ($k in 0..($Starts - 1)) {
    foreach ($arm in $arms.Keys) { $jobs += ,@($arm, $env_name, ($From + $k), $arms[$arm]) }
  }
}
if ($Only -ne "") { $jobs = @($jobs | Where-Object { "$($_[0])_$($_[1])_s$($_[2])" -like $Only }) }
$running = @()
$queue = New-Object System.Collections.Queue
foreach ($j in $jobs) { $queue.Enqueue($j) }
function Finish($r) {
  $code = $r.Proc.ExitCode
  $err = if (Test-Path "$($r.Out).err") { Get-Content "$($r.Out).err" -Raw } else { "" }
  $bad = ($code -ne 0) -or ($err -match "SCRIPT ERROR|Parse Error|Could not find type|Failed to load script")
  $mins = ((Get-Date) - $r.Start).TotalMinutes.ToString("0.0")
  $status = if ($bad) { "FAILED" } else { "ok" }
  "$($r.Name) $status exit=$code $mins min" | Add-Content "$OutDir/progress.txt"
  if (-not $bad) { "ok" | Set-Content "$($r.Out).done" }
}
while ($queue.Count -gt 0 -or $running.Count -gt 0) {
  $still = @()
  foreach ($r in $running) { if ($r.Proc.HasExited) { Finish $r } else { $still += $r } }
  $running = $still
  while ($queue.Count -gt 0 -and $running.Count -lt $MaxParallel) {
    $freeMb = (Get-CimInstance Win32_OperatingSystem).FreePhysicalMemory / 1024
    if ($freeMb -lt 1500) { break }
    if ((Get-GodotCount) -ge 4) { break }
    $j = $queue.Dequeue()
    $name = "$($j[0])_$($j[1])_s$($j[2])"
    $out = "$OutDir/$name.log"
    if (Test-Path "$out.done") { continue }
    $meta = if ($j[3] -ne "") { " --meta=$($j[3])" } else { "" }
    $args = "--headless --path `"$Root`" --script res://tests/sim/growth_pressure_check.gd -- --environments=$($j[1]) --starts=1 --from=$($j[2]) --years=$Years --yearly --seasonal --targets=20,100,500$meta $Extra"
    $proc = Start-Process -FilePath $Godot -ArgumentList $args -WorkingDirectory $Root -PassThru -NoNewWindow -RedirectStandardOutput $out -RedirectStandardError "$out.err"
    $null = $proc.Handle
    $running += @{ Proc = $proc; Name = $name; Out = $out; Start = Get-Date }
  }
  Start-Sleep -Seconds 5
}
"ALL DONE" | Add-Content "$OutDir/progress.txt"
