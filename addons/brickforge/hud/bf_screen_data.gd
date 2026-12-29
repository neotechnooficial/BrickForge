@tool
class_name BFScreenData
extends Resource
## A menu screen: title, pause, shop and so on.

@export var id: StringName
@export var display_name: String = "New Screen"
@export var widgets: Array[BFWidgetData] = []
@export var background: Color = Color(0.04, 0.06, 0.12, 0.6)
@export_enum("fade", "slide", "bricks", "none") var transition: String = "fade"
@export var pauses_game: bool = false
## Action of the back button. Empty means nothing happens.
@export var back_action: String = "back"
## Name of the widget that is selected first.
@export var first_focus: String = ""
@export var music: StringName = &""
## Level shown behind the screen, for a flyover on the title screen.
@export var background_level: StringName = &""
## Place in the Screen Flow graph.
@export var flow_position: Vector2 = Vector2.ZERO
