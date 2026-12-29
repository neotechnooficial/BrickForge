@tool
class_name BFBrickView
extends Node3D
## Shows a [BFBrickSet] while it is edited. Equal parts share one draw call, so changes are quick.

var bricks: BFBrickSet
var hidden_groups: Dictionary[int, bool] = {}
## Only the first bricks are shown when this is 0 or higher.
var limit: int = -1

var _batches: Dictionary[String, MultiMeshInstance3D] = {}


func refresh() -> void:
	var wanted: Dictionary[String, PackedInt32Array] = {}
	var count: int = bricks.size() if limit < 0 else mini(limit, bricks.size())
	for index: int in count:
		if hidden_groups.has(bricks.groups[index]):
			continue
		var key: String = "%s|%s" % [bricks.get_part_id(index), BFBrickColors.get_finish(bricks.colors[index])]
		if not wanted.has(key):
			wanted[key] = PackedInt32Array()
		wanted[key].append(index)
	for key: String in _batches.keys():
		if not wanted.has(key):
			_batches[key].queue_free()
			_batches.erase(key)
	for key: String in wanted:
		_fill(key, wanted[key])


func _fill(key: String, indices: PackedInt32Array) -> void:
	if not _batches.has(key):
		var part: BFPart = BFParts.get_part(key.get_slice("|", 0))
		var node: MultiMeshInstance3D = MultiMeshInstance3D.new()
		var batch: MultiMesh = MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.use_colors = true
		batch.mesh = part.mesh if part != null else _missing_mesh()
		node.multimesh = batch
		node.material_override = BFBrickColors.get_vertex_material(key.get_slice("|", 1))
		add_child(node)
		_batches[key] = node
	var target: MultiMesh = _batches[key].multimesh
	if target.instance_count != indices.size():
		target.instance_count = indices.size()
	var body: BFPart = BFParts.get_part(key.get_slice("|", 0))
	var gap: Transform3D = Transform3D.IDENTITY
	if body != null:
		var shrink: Vector3 = Vector3.ONE - Vector3.ONE * BFBrickBaker.GAP / body.body.size.max(Vector3.ONE * 0.1)
		gap = Transform3D(Basis.from_scale(shrink), body.body.get_center() * (Vector3.ONE - shrink))
	for slot: int in indices.size():
		target.set_instance_transform(slot, bricks.get_transform(indices[slot]) * gap)
		target.set_instance_color(slot, BFBrickColors.get_color(bricks.colors[indices[slot]]))


static func _missing_mesh() -> Mesh:
	var box: BoxMesh = BoxMesh.new()
	box.size = Vector3(0.4, 0.4, 0.4)
	return box
