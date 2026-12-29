@tool
extends BFLogicNode
## Moves an object by an offset, or along the points of a path.

@export var object: StringName
@export var path: PackedVector3Array = PackedVector3Array([Vector3(0.0, 0.0, -4.0)])
@export_range(0.1, 60.0) var seconds: float = 2.0


func get_outputs() -> PackedStringArray:
	return PackedStringArray(["Afterwards"])


func describe() -> String:
	return String(object)


func _run(_input: int, data: Dictionary) -> void:
	var target: BFLevelObject = find_object(object)
	if target == null or path.is_empty():
		go(0, data)
		return
	var start: Vector3 = target.position
	var tween: Tween = target.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	for point: Vector3 in path:
		tween.tween_property(target, ^"position", start + target.basis * point, seconds / path.size())
	tween.tween_callback(go.bind(0, data))
