@tool
class_name BFBrickSet
extends Resource
## Many bricks in compact arrays. Props and figures are made of these.

## Part ids used by this set.
@export var palette: PackedStringArray = PackedStringArray()
## One index into [member palette] per brick.
@export var part_index: PackedInt32Array = PackedInt32Array()
## LDraw color code, or a direct color from [method direct_color].
@export var colors: PackedInt32Array = PackedInt32Array()
## 0 is the fixed part of a prop, 1 is its first moving group, and so on.
@export var groups: PackedInt32Array = PackedInt32Array()
## 12 numbers per brick: X axis, Y axis, Z axis, position.
@export var transforms: PackedFloat32Array = PackedFloat32Array()
## Bricks with the same number above 0 are selected together in the editors. May be shorter than the set.
@export var clusters: PackedInt32Array = PackedInt32Array()
## Paint of every brick: 0 is none, 1 is the first of [member paint_list]. May be shorter than the set.
@export var paints: PackedInt32Array = PackedInt32Array()
@export var paint_list: Array[BFBrickPaint] = []


func size() -> int:
	return part_index.size()


## Color code for any RGB color.
static func direct_color(color: Color) -> int:
	return -1 - (color.to_rgba32() >> 8)


func add(part: String, color: int, transform: Transform3D, group: int = 0) -> int:
	var index: int = palette.find(part)
	if index < 0:
		index = palette.size()
		palette.append(part)
	part_index.append(index)
	colors.append(color)
	groups.append(group)
	transforms.resize(transforms.size() + 12)
	set_transform(size() - 1, transform)
	return size() - 1


func get_part_id(index: int) -> String:
	return palette[part_index[index]]


func get_part(index: int) -> BFPart:
	return BFParts.get_part(get_part_id(index))


func get_transform(index: int) -> Transform3D:
	var at: int = index * 12
	return Transform3D(
		Vector3(transforms[at], transforms[at + 1], transforms[at + 2]), Vector3(transforms[at + 3], transforms[at + 4], transforms[at + 5]),
		Vector3(transforms[at + 6], transforms[at + 7], transforms[at + 8]), Vector3(transforms[at + 9], transforms[at + 10], transforms[at + 11]))


func set_transform(index: int, transform: Transform3D) -> void:
	var at: int = index * 12
	for column: int in 4:
		var vector: Vector3 = transform.origin if column == 3 else transform.basis[column]
		for axis: int in 3:
			transforms[at + column * 3 + axis] = vector[axis]


func set_color(index: int, color: int) -> void:
	colors[index] = color


func set_group(index: int, group: int) -> void:
	groups[index] = group


func remove(index: int) -> void:
	part_index.remove_at(index)
	colors.remove_at(index)
	groups.remove_at(index)
	transforms = transforms.slice(0, index * 12) + transforms.slice(index * 12 + 12)
	if index < clusters.size():
		clusters.remove_at(index)
	if index < paints.size():
		paints.remove_at(index)


## Copy with only the chosen bricks.
func pick(indices: PackedInt32Array) -> BFBrickSet:
	var result: BFBrickSet = BFBrickSet.new()
	for index: int in indices:
		var added: int = result.add(get_part_id(index), colors[index], get_transform(index), groups[index])
		result.set_cluster(added, get_cluster(index))
		result.set_paint(added, get_paint(index))
	return result


func append_set(other: BFBrickSet, offset: Transform3D = Transform3D.IDENTITY) -> void:
	var first_cluster: int = get_next_cluster()
	for index: int in other.size():
		var added: int = add(other.get_part_id(index), other.colors[index], offset * other.get_transform(index), other.groups[index])
		if other.get_cluster(index) > 0:
			set_cluster(added, first_cluster + other.get_cluster(index))
		set_paint(added, other.get_paint(index))


func get_cluster(index: int) -> int:
	return clusters[index] if index < clusters.size() else 0


func set_cluster(index: int, cluster: int) -> void:
	if clusters.size() <= index:
		if cluster == 0:
			return
		clusters.resize(size())
	clusters[index] = cluster


func get_paint(index: int) -> BFBrickPaint:
	var number: int = paints[index] if index < paints.size() else 0
	return paint_list[number - 1] if number > 0 and number <= paint_list.size() else null


func set_paint(index: int, paint: BFBrickPaint) -> void:
	if paint == get_paint(index):
		return
	if paints.size() <= index:
		paints.resize(size())
	var number: int = 0
	if paint != null:
		number = paint_list.find(paint) + 1
		if number == 0:
			paint_list.append(paint)
			number = paint_list.size()
	paints[index] = number
	# Paint that no brick uses is forgotten.
	for unused: int in range(paint_list.size(), 0, -1):
		if not paints.has(unused):
			paint_list.remove_at(unused - 1)
			for at: int in paints.size():
				if paints[at] > unused:
					paints[at] -= 1


func get_next_cluster() -> int:
	var highest: int = 0
	for cluster: int in clusters:
		highest = maxi(highest, cluster)
	return highest + 1


## Everything as arrays, for undo. Cheap, because Godot copies arrays only when they change.
func get_state() -> Array:
	return [palette.duplicate(), part_index.duplicate(), colors.duplicate(), groups.duplicate(), transforms.duplicate(), clusters.duplicate(), paints.duplicate(), paint_list.duplicate()]


func set_state(state: Array) -> void:
	palette = (state[0] as PackedStringArray).duplicate()
	part_index = (state[1] as PackedInt32Array).duplicate()
	colors = (state[2] as PackedInt32Array).duplicate()
	groups = (state[3] as PackedInt32Array).duplicate()
	transforms = (state[4] as PackedFloat32Array).duplicate()
	clusters = (state[5] as PackedInt32Array).duplicate()
	paints = (state[6] as PackedInt32Array).duplicate()
	paint_list = (state[7] as Array[BFBrickPaint]).duplicate()
	emit_changed()


func copy() -> BFBrickSet:
	return duplicate(true) as BFBrickSet


func get_brick_aabb(index: int) -> AABB:
	var part: BFPart = get_part(index)
	return get_transform(index) * part.body if part != null else AABB(get_transform(index).origin, Vector3.ZERO)


func get_aabb() -> AABB:
	var box: AABB = AABB()
	for index: int in size():
		box = get_brick_aabb(index) if index == 0 else box.merge(get_brick_aabb(index))
	return box


func get_group_indices(group: int) -> PackedInt32Array:
	var result: PackedInt32Array = PackedInt32Array()
	for index: int in size():
		if groups[index] == group:
			result.append(index)
	return result
