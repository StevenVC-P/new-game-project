param(
	[Parameter(Mandatory = $true)][string]$Script,
	[string]$ScriptArgs = "",
	[int]$Top = 30,
	[ValidateSet("self", "total")][string]$By = "self",
	[string]$Match = ""
)

# Runs one script under Godot's own profiler and prints the functions it spent its time in. The script has to end by
# itself. Times are about a third longer than without the profiler. The full table: test-logs/profile.txt.
#   .\scripts\dev\profile.ps1 tests/sim/town_bench.gd -ScriptArgs "--town=<file> --days=30" -By total

. (Join-Path $PSScriptRoot "godot_common.ps1")
$Root = (Resolve-Path (Join-Path $PSScriptRoot "..\..")).Path
$Godot = Resolve-GodotBin
Wait-GodotSlot | Out-Null
$Out = Join-Path $Root "test-logs\profile.txt"
New-Item -ItemType Directory -Force -Path (Split-Path $Out) | Out-Null
cmd /c "`"$Godot`" --headless -d --profiling --path `"$Root`" -s $Script -- $ScriptArgs > `"$Out`" 2>&1 < NUL"
python (Join-Path $PSScriptRoot "profile_digest.py") $Out "--top=$Top" "--by=$By" "--match=$Match"
