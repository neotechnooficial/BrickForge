@tool
class_name BFWorldDef
extends BFLevelDef
## A place between the levels: a small hub or an open world. It has one section.

## Only things near the players exist. Turn it on for big worlds.
@export_group("World")
@export var is_open_world: bool = false
## Things appear at this distance.
@export_range(20.0, 300.0, 5.0) var view_distance: float = 60.0
## Minutes of a whole day. 0 keeps the light of the section.
@export_range(0.0, 120.0, 0.5) var day_minutes: float = 0.0
## Place on the travel map, from 0 to 1.
@export var map_position: Vector2 = Vector2(0.5, 0.5)
@export var map_color: Color = Color("4b9f4a")


func _init() -> void:
	stud_target = 0
	minikit_total = 0
	has_free_play = false
	display_name = "New World"
