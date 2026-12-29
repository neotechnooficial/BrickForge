@tool
class_name BFExtraEffect
extends RefCounted
## What an extra does while it is on. Register the script in "extra_effects".

var extra: BFExtra


## Switched on, or a level begins while it is on.
func start() -> void:
	pass


## Runs every physics frame inside a level.
func tick(_level: BFLevel, _delta: float) -> void:
	pass


## Switched off, or the level ends.
func stop() -> void:
	pass
