extends Node
## Loads every script under the given folders; Godot prints any parse/compile error.
## godot --headless --path . res://tools/vareth/parse_check.tscn
func _ready() -> void:
	var bad := 0
	var n := 0
	for dir in ["res://scripts/world/vareth", "res://scripts/world/vareth/locations", "res://scripts/world/sanctuary", "res://scripts/world/sanctuary/locations", "res://scripts/world/aetherion", "res://scripts/world/aetherion/locations", "res://tools/aetherion", "res://scripts/ui", "res://scripts/autoload", "res://tools/vareth"]:
		var d := DirAccess.open(dir)
		if d == null:
			continue
		for f in d.get_files():
			if f.ends_with(".gd"):
				n += 1
				var s = load(dir + "/" + f)
				if s == null or not (s as GDScript).can_instantiate():
					bad += 1
					print("PARSE_BAD ", dir, "/", f)
	print("PARSE_CHECK files=", n, " bad=", bad)
	get_tree().quit()
