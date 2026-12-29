@tool
class_name BFSummonPad
extends BFInteractable
## Calls a vehicle. Pressing special again brings the next one.

## Choices of this pad. Empty offers every unlocked vehicle.
@export var vehicles: Array[StringName] = []
## Types that fit here, such as "core.water" for a harbor. Empty allows all.
@export var types: Array[StringName] = []
## Where the vehicle appears.
@export var spawn_offset: Vector3 = Vector3(0.0, 0.3, 4.0)
@export var color: Color = Color("40a0ff")

var _index: int = -1
var _current: BFVehicle
var _label: Label3D


func _ready() -> void:
	add_child(BFShape.cylinder(0.9, 0.14, color, true))
	_label = BFShape.label("Vehicles", 2.4)
	add_child(_label)


func get_choices() -> Array[StringName]:
	var progress: BFProgress = BF.service(&"progress")
	var result: Array[StringName] = []
	for id: StringName in (vehicles if not vehicles.is_empty() else BF.api.content.get_ids(&"vehicles")):
		var def: BFVehicleDef = BF.api.content.get_item(&"vehicles", id) as BFVehicleDef
		if def != null and (types.is_empty() or def.type in types) and (not vehicles.is_empty() or progress.is_unlocked(&"vehicles", id)):
			result.append(id)
	return result


func _on_begin(character: BFCharacter) -> void:
	character.stop_using()
	var choices: Array[StringName] = get_choices()
	if choices.is_empty() or level == null:
		BFAudio.get_default().play_at(&"denied", global_position)
		return
	if is_instance_valid(_current):
		if _current.driver != null:
			BFAudio.get_default().play_at(&"denied", global_position)
			return
		_current.queue_free()
	_index = (_index + 1) % choices.size()
	summon(choices[_index])
	activate(character)


func summon(id: StringName) -> BFVehicle:
	var def: BFVehicleDef = BF.api.content.get_item(&"vehicles", id) as BFVehicleDef
	_current = level.spawn_object(BFObjectData.make(&"core.vehicle", "%s_vehicle" % object_name, global_transform * spawn_offset, {
		&"vehicle": id, &"respawn_seconds": 0.0,
	}, rad_to_deg(global_rotation.y))) as BFVehicle
	_label.text = def.display_name
	BFVfx.get_default().sparkle(global_transform * spawn_offset + Vector3.UP, color, 30)
	BFAudio.get_default().play_at(&"build_done", global_position)
	return _current


func describe_for_solver(info: BFSolveInfo) -> void:
	var tags: Array[StringName] = []
	for id: StringName in vehicles:
		var def: BFVehicleDef = BF.api.content.get_item(&"vehicles", id) as BFVehicleDef
		if def != null:
			tags.append_array(BFVehicle.get_solver_tags(def))
	info.set_meta(&"gives_tags", tags)
