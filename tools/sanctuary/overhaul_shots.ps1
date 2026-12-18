param([string]$Out = "before", [string[]]$Only = @())
# Fixed comparison shot list for the Sanctuary visual overhaul (same framing for BEFORE and AFTER).
$root = "C:/Users/CHINMAY MISHRA/Downloads/hollowknight_stage1_wip"
$shots = [ordered]@{
	"01_approach"      = "1.5,g,-112:180:10:7"
	"02_approach_view" = "1.5,g,-96:180:6:8"
	"03_courtyard"     = "0,g,-24:180:14:9"
	"04_watchtower"    = "-10,g,-50:0:10:9"
	"05_woods"         = "-74,g,-34:90:10:8"
	"06_bastion"       = "-33,g,26:90:14:9"
	"07_keep"          = "-49,0.4,32:90:20:5"
	"08_hospice"       = "46,g,-20:0:12:9"
	"09_aqueduct"      = "56,g,-6:270:12:9"
	"10_archive_hall"  = "0,-17,74:0:20:6"
	"11_bells"         = "-34,-21,34:0:14:6"
	"12_sanctum"       = "0,-23,10:0:14:8"
	"13_waygate"       = "-113,g,-12:90:30:8"
}
$a = @("--path", "$root/hollowknight", "res://tools/sanctuary/shots.tscn", "--", "--out=$root/shots/overhaul/$Out", "--settle=1.6")
foreach ($k in $shots.Keys) { if ($Only.Count -eq 0 -or $Only -contains $k) { $a += "--shot=${k}:$($shots[$k])" } }
& "$root/run_godot.ps1" -TimeoutSec 300 -GodotArgs $a 2>&1 | Where-Object { $_ -match "SHOT |SCRIPT ERROR|at: res|TIMEOUT" }
