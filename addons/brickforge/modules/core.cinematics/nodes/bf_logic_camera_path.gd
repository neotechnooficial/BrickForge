@tool
extends BFLogicNode
## The camera flies past several objects and comes back.

## Objects the camera looks at, one after another.
@export var targets: Array[StringName] = []
@export_range(0.5, 20.0) var seconds_each: float = 2.0
@export_range(2.0, 40.0) var distance: float = 8.0

var _view: BFCameraFixed
var _time: float = -1.0
var _data: Dictionary = {}


func get_outputs() -> PackedStringArray:
	return PackedStringArray(["Afterwards"])


func describe() -> String:
	return "%d objects" % targets.size()


func _run(_input: int, data: Dictionary) -> void:
	_data = data
	_time = 0.0
	_view = BFCameraFixed.new()
	_place()
	BF.api.camera.push_mode(self, _view)


func _tick(delta: float) -> void:
	if _time < 0.0:
		return
	_time += delta
	if _time >= targets.size() * seconds_each:
		_time = -1.0
		BF.api.camera.pop_mode(self)
		go(0, _data)
	else:
		_place()


func _place() -> void:
	var step: float = _time / seconds_each
	var index: int = int(step)
	var here: Vector3 = _get_place(index)
	var place: Vector3 = here.lerp(_get_place(index + 1), smoothstep(0.7, 1.0, step - index))
	_view.transform = BFCameraMode.look(place + Vector3(0.3, 0.6, 0.8).normalized() * distance, place)


func _get_place(index: int) -> Vector3:
	var target: BFLevelObject = find_object(targets[clampi(index, 0, targets.size() - 1)]) if not targets.is_empty() else null
	return target.global_position + Vector3.UP if target != null else Vector3.UP


func _stop() -> void:
	BF.api.camera.pop_mode(self)
