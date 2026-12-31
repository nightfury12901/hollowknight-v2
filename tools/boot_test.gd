extends Node
## Starts the game the way a player does (menu, then New or Continue), on its own save slot, and leaves again.
##   godot --path . res://tools/boot_test.tscn -- --go=new|continue
func _ready() -> void:
	var w := Node.new()
	w.set_script(load("res://tools/boot_watch.gd"))
	get_tree().root.add_child.call_deferred(w)
