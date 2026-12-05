param([int]$MaxParallel = 2, [string]$OutDir = "test-logs/wood4m", [string]$Only = "", [int]$Years = 6, [string]$Sites = "all")
# WOOD4M runner (adapted from WOOD3's). Plays the fixed job list of growth_pressure_check (2 at a time, 4 Godot at most on the machine, free memory
# checked, failed runs marked), skipping jobs whose .done file exists. Run from the worktree root.
$ErrorActionPreference = "Stop"
$Root = (Get-Location).Path
. (Join-Path $Root "scripts\dev\godot_common.ps1")
$env:NGG_QUIET_LOGS = "1"
$Godot = Resolve-GodotBin $Root
New-Item -ItemType Directory -Force -Path $OutDir | Out-Null
$fix = "upkeep_tools_reach,vacant_not_producer,arrivals_read_hunger,land_failing_review,hearths_warm_in_part"
$jobs = @()
$envs = if ($Sites -eq "all") { @("balanced", "forested", "fertile_valley") } else { @("balanced") }
$ks = if ($Sites -eq "all") { 0..3 } else { 2..2 }
foreach ($arr in 4, 0) {
  foreach ($env_name in $envs) {
    foreach ($k in $ks) {
      $jobs += ,@("W4_off", $arr, $env_name, $k, "$fix,wood_reckoning")
      $jobs += ,@("W4_on", $arr, $env_name, $k, "$fix,wood_reckoning,work_for_wood")
    }
  }
}
if ($Only -ne "") { $jobs = @($jobs | Where-Object { "$($_[0])_a$($_[1])_$($_[2])_s$($_[3])" -like $Only }) }
$running = @()
$queue = New-Object System.Collections.Queue
foreach ($j in $jobs) { $queue.Enqueue($j) }
function Finish($r) {
  $p = $r.Proc
  $code = $p.ExitCode
  $err = if (Test-Path "$($r.Out).err") { Get-Content "$($r.Out).err" -Raw } else { "" }
  $bad = ($code -ne 0) -or ($err -match "SCRIPT ERROR|Parse Error|Could not find type|Failed to load script")
  $mins = ((Get-Date) - $r.Start).TotalMinutes.ToString("0.0")
  $status = if ($bad) { "FAILED" } else { "ok" }
  "$($r.Name) $status exit=$code $mins min" | Add-Content "$OutDir/progress.txt"
  if (-not $bad) { "ok" | Set-Content "$($r.Out).done" }
}
while ($queue.Count -gt 0 -or $running.Count -gt 0) {
  $still = @()
  foreach ($r in $running) {
    if ($r.Proc.HasExited) { Finish $r } else { $still += $r }
  }
  $running = $still
  while ($queue.Count -gt 0 -and $running.Count -lt $MaxParallel) {
    $freeMb = (Get-CimInstance Win32_OperatingSystem).FreePhysicalMemory / 1024
    if ($freeMb -lt 1500) { break }
    if ((Get-GodotCount) -ge 4) { break }
    $j = $queue.Dequeue()
    $name = "$($j[0])_a$($j[1])_$($j[2])_s$($j[3])"
    $out = "$OutDir/$name.log"
    if (Test-Path "$out.done") { continue }
    $args = "--headless --path `"$Root`" --script res://tests/sim/growth_pressure_check.gd -- --environments=$($j[2]) --starts=1 --from=$($j[3]) --years=$Years --arrivals=$($j[1]) --yearly --seasonal --targets=20,100,500 --meta=$($j[4])"
    $proc = Start-Process -FilePath $Godot -ArgumentList $args -WorkingDirectory $Root -PassThru -NoNewWindow -RedirectStandardOutput $out -RedirectStandardError "$out.err"
    $null = $proc.Handle
    $running += @{ Proc = $proc; Name = $name; Out = $out; Start = Get-Date }
  }
  Start-Sleep -Seconds 5
}
"ALL DONE" | Add-Content "$OutDir/progress.txt"
