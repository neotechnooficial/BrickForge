@tool
class_name BFCharactersApi
extends RefCounted
## Character extensions for modules.

## Stat id -> default value. Every new character gets a copy.
var default_stats: Dictionary[StringName, Variant] = {}


func add_stat(id: StringName, default_value: Variant) -> void:
	default_stats[id] = default_value
