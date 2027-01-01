extends SceneTree
## Writes the licence texts that must go out with anything made in Godot. -s tools/release/engine_licence.gd -- --out=PATH
func _init() -> void:
	var out := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.trim_prefix("--out=")
	var t := "This game is made with Godot Engine %s.\n\n%s\n\n\nPARTS MADE BY OTHERS IN GODOT ENGINE\n" % [Engine.get_version_info()["string"], Engine.get_license_text()]
	for c in Engine.get_copyright_info():
		t += "\n" + String(c["name"]) + "\n"
		for p in c["parts"]:
			for w in p["copyright"]: t += "    (c) " + String(w) + "\n"
			t += "    Licence: " + String(p["license"]) + "\n"
	var l := Engine.get_license_info()
	for k in l: t += "\n\n----- %s -----\n\n%s\n" % [k, l[k]]
	var f := FileAccess.open(out, FileAccess.WRITE)
	f.store_string(t)
	f.close()
	quit()
