@tool
class_name BFTerminal
extends BFInteractable
## Computer, foreign panel or ancient tablet. Using it starts a mini-game.

@export_enum("core.maze", "core.pipes", "core.symbols", "core.rhythm", "core.quick_time", "core.pick_part", "none") var minigame: String = "core.maze"
## Id of a mini-game from a module. Replaces the one above.
@export var custom_minigame: StringName = &""
@export_range(1, 3) var difficulty: int = 1
@export var color: Color = Color("2b6f8a")
@export var only_once: bool = true


func _ready() -> void:
	var stand: Node3D = Node3D.new()
	stand.add_child(BFShape.brick(Vector3(0.8, 0.96, 0.4), Color("5a5f66"), false))
	var screen: BoxMesh = BoxMesh.new()
	screen.size = Vector3(0.7, 0.45, 0.06)
	var glass: MeshInstance3D = BFShape.mesh(screen, color.lightened(0.3), Vector3(0.0, 1.15, 0.05), true)
	glass.rotation.x = -0.4
	stand.add_child(glass)
	show_body(Vector3(0.8, 0.96, 0.4), color, true, stand)


func _on_begin(character: BFCharacter) -> void:
	var id: StringName = custom_minigame if not custom_minigame.is_empty() else StringName(minigame)
	if id == &"none":
		_on_done(true, character)
	else:
		BFMiniGameHost.get_default().start(id, character, {&"difficulty": difficulty}, _on_done.bind(character))


func _on_done(success: bool, character: BFCharacter) -> void:
	if not success or not is_enabled:
		return
	if only_once:
		is_enabled = false
	activate(character)
