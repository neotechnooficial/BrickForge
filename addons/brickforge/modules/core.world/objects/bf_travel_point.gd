@tool
class_name BFTravelPoint
extends BFInteractable
## Stop of the fast travel network. Players find it by coming close.

@export var title: String = "Town Square"
## "Places" shows this world, "worlds" the map of all worlds.
@export_enum("travel", "worlds") var map: String = "travel"
@export var color: Color = Color("f2b705")


func _ready() -> void:
	var post: Node3D = BFShape.cylinder(0.14, 2.4, Color("6d7480"))
	post.position.y = 1.2
	show_body(Vector3(0.8, 2.6, 0.8), color, true, _make_sign(post) if prop.is_empty() else null)
	add_child(BFShape.label(title, 3.2))


func _make_sign(post: Node3D) -> Node3D:
	var root: Node3D = Node3D.new()
	root.add_child(post)
	var board: Node3D = BFShape.brick(Vector3(1.6, 0.48, 0.2), color, false)
	board.position.y = 2.1
	root.add_child(board)
	return root


func _physics_process(_delta: float) -> void:
	if Engine.is_editor_hint() or level == null or not BFWorld.is_in_world() or BFTravel.get_flags().has(BFTravel.get_point_key(BFLevel.current.def.id, object_name)):
		return
	var character: BFCharacter = level.get_nearest_character(global_position, 5.0)
	if character != null and character.get_player() != null:
		BFTravel.discover(BFLevel.current.def.id, object_name)
		BFHud.show_message("%s: %s" % [tr("Travel point found"), tr(title)])
		BFAudio.get_default().play(&"collect")
		send(&"found", {&"character": character})


func can_use(character: BFCharacter) -> bool:
	return character.get_player() != null and super(character)


func _on_begin(character: BFCharacter) -> void:
	character.stop_using()
	activate(character)
	BFMenus.get_default().open(StringName(map))


func get_logic_events() -> Array[StringName]:
	return [&"found", &"activated"]


func get_map_color() -> Color:
	return color


func describe_for_solver(info: BFSolveInfo) -> void:
	info.required = required
	info.reach = radius
	info.events = [&"found", &"activated"]
