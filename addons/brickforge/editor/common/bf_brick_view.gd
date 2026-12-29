@tool
class_name BFBrickView
extends Node3D
## Shows a [BFBrickSet] while it is edited. Equal parts share one draw call, so changes are quick.

var bricks: BFBrickSet
var hidden_groups: Dictionary[int, bool] = {}
## Only the first bricks are shown when this is 0 or higher.
var limit: int = -1

var _batches: Dictionary[String, MultiMeshInstance3D] = {}
## Painted bricks: [part, paint].
var _painted: Dictionary[int, Array] = {}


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
	_refresh_paint(count)


func _refresh_paint(count: int) -> void:
	for index: int in _painted.keys():
		if index >= count or bricks.get_paint(index) == null or hidden_groups.has(bricks.groups[index]) or StringName(bricks.get_part_id(index)) != _painted[index][2] or bricks.get_paint(index) != _painted[index][1]:
			(_painted[index][0] as BFPaintPart).node.queue_free()
			_painted.erase(index)
	if bricks.paint_list.is_empty():
		return
	for index: int in mini(count, bricks.paints.size()):
		if bricks.get_paint(index) != null and not hidden_groups.has(bricks.groups[index]):
			get_paint_part(index)


## The brick as something to paint on, or null when its part is missing.
func get_paint_part(index: int) -> BFPaintPart:
	var body: BFPart = bricks.get_part(index)
	if body == null:
		return null
	if not _painted.has(index):
		var holder: Node3D = Node3D.new()
		add_child(holder)
		var made: BFPaintPart = BFPaintPart.new(StringName(str(index)), holder, Color.WHITE, BFPaintSurface.for_part.bind(body))
		var paint: BFBrickPaint = bricks.get_paint(index)
		if paint != null:
			for side: StringName in paint.sides:
				made.set_art(side, paint.sides[side])
		_painted[index] = [made, paint, StringName(body.id)]
	var part: BFPaintPart = _painted[index][0]
	part.node.transform = bricks.get_transform(index) * BFBrickBaker.get_gap(body)
	part.color = BFBrickColors.get_color(bricks.colors[index])
	return part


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
		gap = BFBrickBaker.get_gap(body)
	for slot: int in indices.size():
		target.set_instance_transform(slot, bricks.get_transform(indices[slot]) * gap)
		target.set_instance_color(slot, BFBrickColors.get_color(bricks.colors[indices[slot]]))


static func _missing_mesh() -> Mesh:
	var box: BoxMesh = BoxMesh.new()
	box.size = Vector3(0.4, 0.4, 0.4)
	return box
