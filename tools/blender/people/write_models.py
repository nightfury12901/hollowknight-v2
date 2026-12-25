"""Points the game's foes at the new bodies: data/combat/models.json. python write_models.py <build dir>"""
import json, os, sys
ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../..")); P = ROOT + "/data/combat/models.json"
FOES = "hollowed_knight frostbound_archer pale_wraith blightcaller hollow_acolyte oathbound_captain rootbound_stalker thornbound oathbreaker_sentinel blightmaw gate_breaker".split()
d = json.load(open(P, encoding="utf-8")) if os.path.exists(P) else {}
for f in FOES:
    if not os.path.exists(f"{ROOT}/assets/characters/cast/{f}.glb"): continue
    e = d.setdefault(f, {}); e["path"] = f"res://assets/characters/cast/{f}.glb"; s = f"{sys.argv[1]}/{f}.strike.json"
    if os.path.exists(s): e["strike"] = json.load(open(s))
json.dump(d, open(P, "w", encoding="utf-8"), indent="\t"); print(len(d), "foes")
