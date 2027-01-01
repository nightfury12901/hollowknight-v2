"""Builds the Windows copy. Run from the project folder:
  python tools/release/make_release.py --godot <editor exe> --template <windows_release_x86_64.exe> --out <folder outside the project> [--test]
--test makes a second pack that also holds the test scenes, to be played with the editor program (--main-pack); it is never given out.
What stays behind: tools, notes, source files, and the earlier versions of bodies that CastLook.newest() passes over."""
import argparse, glob, json, os, re, shutil, struct, subprocess

CAST = "assets/characters/cast/"
OUT = ["tools/*", "docs/*", "tests/*", "reference/*", "recordings/*", "saves/*", "systems/*", "_repair_backups/*", "GameDev-References/*",
       "kael_rigging_agent_package/*", "kael_upper_rig_work/*", "assets/blender_sources/*", "data/skills/*", "assets/characters/kael_v3/*", "assets/characters/kael_v4/*",
       "scenes/showcase/*", "scenes/vareth_poc/*", "assets/megascans/_pipeline_test/*", "assets/audio/combat/*", "walk_cycle_simulation.png", "*.md", "*.zip", "*.blend", "*.py", "*.mp4", "*.avi",
       "dark knight 3d model.glb", "assets/characters/kael_upper_body_rig_prototype.glb"]
# Older bodies that something still asks for by name.
KEEP = {"aera_armed", "sentinel", "sky_dragon"}

def version(n):
    return int(n[-1]) if re.search(r"_v\d$", n) else 1

def pictures_of(glb):
    """the pictures a body carries inside itself; the editor lays them out beside it as <body>_<picture>"""
    with open(glb, "rb") as f:
        f.read(12); n = struct.unpack("<I4x", f.read(8))[0]; d = json.loads(f.read(n))
    return {os.path.splitext(i.get("name") or "")[0] for i in d.get("images", [])} | {i.get("name") or "" for i in d.get("images", [])}

def older_bodies():
    names = sorted(os.path.basename(p)[:-4] for p in glob.glob(CAST + "*.glb"))
    base = lambda n: re.sub(r"_v\d$", "", n)
    old = {n for n in names if n not in KEEP and any(base(m) == base(n) and version(m) > version(n) for m in names)}
    out, pics = [], {}
    for f in os.listdir(CAST):
        if f.endswith(".import"):
            continue
        mine = [n for n in names if f == n + ".glb" or f.startswith(n + "_")]
        own = max(mine, key=len) if mine else ""
        if own not in old:
            continue
        if f == own + ".glb" or os.path.splitext(f)[0][len(own) + 1:] in pics.setdefault(own, pictures_of(CAST + own + ".glb")):
            out.append(CAST + f)
    return sorted(out)

def preset(i, name, path, template, exclude):
    return f'''[preset.{i}]

name="{name}"
platform="Windows Desktop"
runnable={"true" if i == 0 else "false"}
advanced_options=true
dedicated_server=false
custom_features=""
export_filter="all_resources"
include_filter="data/*.json,assets/packed/*.bin"
exclude_filter="{",".join(exclude)}"
export_path=""
script_export_mode=2

[preset.{i}.options]

custom_template/debug=""
custom_template/release="{template}"
debug/export_console_wrapper=0
binary_format/embed_pck=false
binary_format/architecture="x86_64"
texture_format/s3tc_bptc=true
texture_format/etc2_astc=false
codesign/enable=false
application/modify_resources=true
application/icon="res://assets/ui/icon.ico"
application/file_version="0.9.1.0"
application/product_version="0.9.1.0"
application/product_name="The Hollow Crown"
application/file_description="The Hollow Crown"
application/export_angle=0
application/export_d3d12=0

'''

def main():
    a = argparse.ArgumentParser()
    a.add_argument("--godot", required=True); a.add_argument("--template", required=True); a.add_argument("--out", required=True)
    a.add_argument("--test", action="store_true")
    o = a.parse_args()
    out = os.path.abspath(o.out); os.makedirs(out, exist_ok=True)
    old = older_bodies()
    print("left behind: %d files of older bodies" % len(old))
    ex = OUT + old
    test_ex = [e for e in ex if e != "tools/*"] + ["tools/blender/*", "tools/shots_out/*", "tools/sanctuary_phase1/*", "tools/art/*", "tools/megascans/*", "tools/voice/*", "tools/audio/*"]
    with open("export_presets.cfg", "w", encoding="utf8", newline="\n") as f:
        t = os.path.abspath(o.template).replace("\\", "/")
        f.write(preset(0, "Windows", out, t, ex) + preset(1, "Windows test", out, t, test_ex))
    jobs = [["--export-pack", "Windows test", os.path.join(out, "test.pck")]] if o.test else [["--export-release", "Windows", os.path.join(out, "The Hollow Crown.exe")]]
    # Two models are read as they are (sanctuary_environment.gd), and an imported model is not packed as it is: they go in as copies.
    src = open("scripts/world/sanctuary_environment.gd", encoding="utf8").read()
    os.makedirs("assets/packed", exist_ok=True)
    for m in re.findall(r'_GLB := "res://([^"]+)"', src):
        shutil.copyfile(m, "assets/packed/" + os.path.basename(m) + ".bin")
    for j in jobs:
        r = subprocess.run([o.godot, "--headless", "--path", "."] + j, capture_output=True, text=True, encoding="utf8", errors="replace")
        bad = [l for l in (r.stdout + r.stderr).splitlines() if "ERROR" in l]
        print(j[1], "exit", r.returncode, "errors", len(bad)); print("\n".join(bad[:15]))
    for f in os.listdir(out):
        p = os.path.join(out, f)
        if os.path.isfile(p):
            print("%-32s %8.1f MB" % (f, os.path.getsize(p) / 1e6))

if __name__ == "__main__":
    main()
