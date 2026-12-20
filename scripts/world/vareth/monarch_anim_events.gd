extends Node
## Receives the Monarch's animation events. monarch_boss.gd adds a method track to each attack clip
## that calls fire("<event>") at the impact frames; the boss listens to `fired`.

signal fired(event: String)

func fire(event: String) -> void:
	fired.emit(event)
