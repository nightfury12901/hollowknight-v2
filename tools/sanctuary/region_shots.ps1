# Fixed cameras for every major location in the Sanctuary and Vareth (before/after comparisons).
#   powershell -File tools/sanctuary/region_shots.ps1 -Out <dir> [-Only sa|va] [-Extra "--flag ..."]
param([string]$Out, [string]$Only = "", [string[]]$Extra = @())
$runner = "C:/Users/CHINMAY MISHRA/Downloads/hollowknight_stage1_wip/run_godot.ps1"
$sa = @(
  "sa_approach:0,g,-118:180:-6:8", "sa_watchtower:-6,g,-50:40:-4:9", "sa_courtyard:0,g,-24:180:-8:8",
  "sa_courtyard_n:0,g,20:0:-6:10", "sa_hospice:29,g,-30:-90:-6:8", "sa_frozen_aqueduct:57,g,-12:-90:-4:9",
  "sa_bastion:-40,g,24:60:-6:8", "sa_woods:-74,g,-34:90:-4:8", "sa_wood_shrine:-78,g,-39:90:-6:7",
  "sa_gorge:-112,g,-3:0:-6:8", "sa_ancient_way:-112,g,-12:90:-4:7", "sa_archive_hall:0,-21,70:0:-6:6",
  "sa_archive_stacks:0,-21,52:0:-6:6", "sa_archive_bells:-34,-21,31:0:-6:6", "sa_antechamber:0,-21,30:0:-6:6",
  "sa_sanctum:0,-23,12:0:-6:6"
)
$va = @(
  "va_gorge:-175,g,-14:90:-6:8", "va_approach:-240,g,2:90:-6:8", "va_gate:-264,g,6:0:-6:8",
  "va_canopy:-226,g,-80:180:-6:8", "va_hearthward:-312,g,4:90:-6:8", "va_hearthward_2:-325,g,-10:0:-6:9",
  "va_hollow_roots:-275,-17,-40:90:-6:6", "va_aqueduct:-344,g,60:90:-6:8", "va_aqueduct_2:-340,g,100:0:-8:12",
  "va_river:-296,g,112:90:-6:8", "va_grove:-408,g,-114:90:-6:8", "va_river_road:-436,g,164:90:-6:8",
  "va_rootbound_sanctum:-450,-3,30:90:-6:6", "va_monarch_basin:-440,-23,-30:180:-6:8"
)
# Extra cameras added in the second pass (their "before" was shot on the original scripts).
$sx = @(
  "sx_court_ne:12,g,8:-45:-6:9", "sx_bastion_out:-28,g,30:90:-4:10", "sx_hermitage:-74,g,-10:49:-4:7",
  "sx_bells_south:-34,-21,26:0:14:6", "sx_stacks_aisle:0,-21,57:0:-6:8",
  "sx_hospice_front:46,g,-15:0:-4:8", "sx_ramparts:2,g,-90:90:-4:8", "sx_archive_stacks2:-10,-21,49:-90:4:6"
)
$vx = @(
  "vx_aq_tower:-332,g,36:90:8:10", "vx_aq_piers:-330,g,110:90:-2:10",
  "vx_hearth_square:-320,g,4:180:-10:12", "vx_lock:-428,g,30:90:-2:9", "vx_forest:-225,g,-20:90:-4:8",
  "vx_canopy2:-235,g,-110:0:-4:8", "vx_grove2:-415,g,-125:90:-4:9"
)
$list = @()
if ($Only -eq "x") { $list = $sx + $vx; $Only = "none" }
if ($Only -eq "all") { $list = $sx + $vx }
if ($Only -ne "va" -and $Only -ne "none") { $list += $sa }
if ($Only -ne "sa" -and $Only -ne "none") { $list += $va }
New-Item -ItemType Directory -Force $Out | Out-Null
$args2 = @("res://tools/sanctuary/shots.tscn", "--", "--out=$Out") + $Extra + ($list | ForEach-Object { "--shot=$_" })
& $runner -TimeoutSec 900 -GodotArgs $args2 | Select-String -Pattern "SCRIPT ERROR|SHOTS_DONE" | ForEach-Object { $_.Line }
