extends Node3D
## What Echo is asked at one of the four panes in the Chamber of Hours (palace.gd, memory_warden.gd).
var live := Callable()
func can() -> bool: return live.is_valid() and bool(live.call())
