@tool
class_name BFHudLayout
extends Resource
## In-game HUD for one situation.

@export var id: StringName
@export var display_name: String = "New Layout"
## "normal", "vehicle", "boss", "hub" or "mini_game". Modules can use their own names.
@export var context: StringName = &"normal"
@export var widgets: Array[BFWidgetData] = []
## Bigger or smaller widgets.
@export_range(0.5, 2.0, 0.05) var scale: float = 1.0
## Free space at the edges, for televisions.
@export_range(0.0, 80.0, 1.0) var margin: float = 0.0
