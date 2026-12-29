@tool
class_name BFLevelDoor
extends BFInteractable
## Entrance to a level. Shows what is missing when the level is locked.

@export var level_id: StringName = &""
@export var size: Vector3 = Vector3(2.4, 2.88, 0.8)
@export var color: Color = Color("2a7de1")

var _label: Label3D
var _glow: MeshInstance3D


func _ready() -> void:
	show_body(size, color, true, _make_frame() if prop.is_empty() else null)
	_label = BFShape.label("", size.y + 0.9)
	add_child(_label)
	refresh()


func _make_frame() -> Node3D:
	var frame: Node3D = Node3D.new()
	for side: float in [-1.0, 1.0] as Array[float]:
		var post: Node3D = BFShape.brick(Vector3(0.4, size.y, size.z), color)
		post.position.x = side * (size.x * 0.5 - 0.2)
		frame.add_child(post)
	var top: Node3D = BFShape.brick(Vector3(size.x + 0.4, 0.48, size.z), color.lightened(0.2))
	top.position.y = size.y
	frame.add_child(top)
	var field: BoxMesh = BoxMesh.new()
	field.size = Vector3(size.x - 0.8, size.y, 0.12)
	_glow = BFShape.mesh(field, Color(0.6, 0.85, 1.0, 0.6), Vector3.UP * size.y * 0.5, true)
	frame.add_child(_glow)
	return frame


func get_def() -> BFLevelDef:
	return BF.api.content.get_item(&"levels", level_id) as BFLevelDef


func is_open() -> bool:
	return get_def() != null and (BF.service(&"progress") as BFProgress).is_unlocked(&"levels", level_id)


func refresh() -> void:
	var def: BFLevelDef = get_def()
	if def == null:
		_label.text = "?"
		return
	if level == null or Engine.is_editor_hint():
		_label.text = def.display_name
		return
	var detail: String = BFBinding.format((BF.service(&"progress") as BFProgress).get_level_completion(level_id), "percent") if is_open() else BFMenuActions.explain_lock(def.unlock)
	_label.text = "%s\n%s" % [tr(def.display_name), detail]
	if _glow != null:
		_glow.visible = is_open()


func _on_begin(character: BFCharacter) -> void:
	character.stop_using()
	refresh()
	if not is_open():
		BFAudio.get_default().play_at(&"denied", global_position)
		return
	BFTravel.get_flags()["door"] = String(object_name)
	if BFWorld.is_in_world():
		BFTravel.get_flags()["world"] = String(BFLevel.current.def.id)
	activate(character)
	var record: Dictionary = (BF.service(&"progress") as BFProgress).get_level(level_id)
	if get_def().has_free_play and record["story"]:
		BFMenus.get_default().values["door"] = {"name": get_def().display_name, "info": get_def().description, "id": level_id}
		BFMenus.get_default().open(&"level_door")
	else:
		BFLevel.open(level_id)


func get_map_color() -> Color:
	return Color("ffffff") if is_open() else Color("8a8f98")


func describe_for_solver(info: BFSolveInfo) -> void:
	info.required = required
	info.reach = radius
	info.events = [&"activated"]
