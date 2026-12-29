@tool
class_name BFDetector
extends RefCounted
## Beams of light above collectibles that were not found yet.

static var _beams: Dictionary[BFLevelObject, MeshInstance3D] = {}


static func update(level: BFLevel) -> void:
	for object: Variant in _beams.keys():
		if not is_instance_valid(object) or not is_instance_valid(_beams[object]):
			if is_instance_valid(_beams[object]):
				_beams[object].queue_free()
			_beams.erase(object)
	for object: BFLevelObject in level.get_objects().values():
		if _beams.has(object):
			continue
		var type_id: StringName = get_type(object)
		var type: BFCollectibleType = BFCollectibleType.find(type_id) if not type_id.is_empty() else null
		if type == null or type.scope == BFCollectibleType.Scope.LOOT:
			continue
		var info: BFSolveInfo = BFSolveInfo.new()
		object.describe_for_solver(info)
		if level.session.is_known(type_id, info.key):
			continue
		var beam: MeshInstance3D = BFShape.cylinder(0.09, 14.0, Color(type.color, 0.45), true)
		level.add_effect(beam)
		beam.global_position = object.global_position + Vector3.UP * 7.4
		_beams[object] = beam


static func is_on() -> bool:
	return not _beams.is_empty()


static func get_shown() -> Array[BFLevelObject]:
	var result: Array[BFLevelObject] = []
	for object: Variant in _beams.keys():
		if is_instance_valid(object):
			result.append(object)
	return result


static func get_type(object: BFLevelObject) -> StringName:
	if object is BFCollectible:
		return (object as BFCollectible).type_id
	if object is BFPeril:
		return (object as BFPeril).type_id
	return (object as BFDestructible).contains if object is BFDestructible else &""


static func clear() -> void:
	for beam: Variant in _beams.values():
		if is_instance_valid(beam):
			(beam as Node).queue_free()
	_beams.clear()
