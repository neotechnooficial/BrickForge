@tool
extends BFLogicNode
## The camera looks at an object for a moment, for example at a door that opens.

@export var object: StringName
@export_range(0.5, 20.0) var seconds: float = 2.5
@export_range(2.0, 40.0) var distance: float = 7.0

var _left: float = 0.0
var _data: Dictionary = {}


func get_outputs() -> PackedStringArray:
	return PackedStringArray(["Afterwards"])


func describe() -> String:
	return String(object)


func _run(_input: int, data: Dictionary) -> void:
	var target: BFLevelObject = find_object(object)
	if target == null:
		go(0, data)
		return
	var view: BFCameraFixed = BFCameraFixed.new()
	var place: Vector3 = target.global_position + Vector3.UP
	var from: Vector3 = place + (target.global_basis.z.normalized() + Vector3.UP * 0.5) * distance
	view.transform = BFCameraMode.look(from, place)
	BF.api.camera.push_mode(self, view)
	_left = seconds
	_data = data


func _tick(delta: float) -> void:
	if _left <= 0.0:
		return
	_left -= delta
	if _left <= 0.0:
		BF.api.camera.pop_mode(self)
		go(0, _data)


func _stop() -> void:
	BF.api.camera.pop_mode(self)
