@tool
class_name BFObjectTool
extends Node
## Places, selects and moves the objects of a level. Every object is shown by its real node.

signal objects_changed
signal selection_changed
signal status_changed(text: String)

var level: BFLevelData
var history: BFEditHistory
var view: BFEditor3DView
var picker: BFBrickPicker
var is_active: bool = false
var selection: Array[BFObjectData] = []
## Object that follows the mouse until it is placed.
var pending: BFObjectData
var step: float = BF.STUD
var turn_step: float = 90.0

static var clipboard: Array[BFObjectData] = []

var _root: Node3D = Node3D.new()
var _holders: Dictionary[BFObjectData, Node3D] = {}
var _boxes: Dictionary[BFObjectData, AABB] = {}
var _ghost: Node3D
var _drag_from: Variant = null
var _drag_starts: Array[Transform3D] = []
var _drag_lift: float = 0.0
var _box_start: Vector2 = Vector2.INF


func setup(data: BFLevelData, edit_history: BFEditHistory, target_view: BFEditor3DView, brick_picker: BFBrickPicker) -> void:
	level = data
	history = edit_history
	picker = brick_picker
	if view == null:
		view = target_view
		_root.process_mode = Node.PROCESS_MODE_DISABLED
		view.root.add_child(_root)
		view.tool_input.connect(_on_input)
	pending = null
	selection.clear()
	rebuild()


## Creates all previews again.
func rebuild() -> void:
	for holder: Node3D in _holders.values():
		holder.free()
	_holders.clear()
	_boxes.clear()
	for object: BFObjectData in level.objects:
		_show(object)
	_changed()


func _changed() -> void:
	selection = selection.filter(func(object: BFObjectData) -> bool: return object in level.objects)
	_show_selection()
	objects_changed.emit()
	selection_changed.emit()


# --- Previews ----------------------------------------------------------------------------------

func _show(object: BFObjectData) -> void:
	if _holders.has(object):
		_holders[object].free()
	var holder: Node3D = make_preview(object)
	_root.add_child(holder)
	holder.transform = object.transform
	_holders[object] = holder
	_boxes[object] = _get_box(holder)


## The real object, or a marker for things that are invisible in the game.
static func make_preview(object: BFObjectData) -> Node3D:
	var holder: Node3D = Node3D.new()
	var type: BFObjectType = BF.api.objects.get_type(object.type)
	if type == null:
		holder.add_child(BFShape.brick(Vector3(0.8, 0.8, 0.8), Color.MAGENTA, false))
		holder.add_child(_label("Unknown: %s" % object.type, 1.2))
		return holder
	var plain: BFObjectData = object.duplicate(false)
	plain.transform = Transform3D.IDENTITY
	var node: BFLevelObject = BF.api.objects.instantiate(plain)
	holder.add_child(node)
	holder.set_meta(&"node", node)
	holder.ready.connect(func() -> void: _add_marker(holder, node, type), CONNECT_ONE_SHOT)
	return holder


static func _add_marker(holder: Node3D, node: BFLevelObject, type: BFObjectType) -> void:
	if not node.find_children("*", "VisualInstance3D", true, false).is_empty():
		return
	var size: Variant = node.get(&"size")
	var tint: Color = Color(0.3, 0.7, 1.0, 0.18)
	if size is Vector3:
		var box: BoxMesh = BoxMesh.new()
		box.size = size
		var area: MeshInstance3D = BFShape.mesh(box, tint, Vector3.UP * (size as Vector3).y * 0.5)
		area.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		holder.add_child(area)
	else:
		holder.add_child(BFShape.cylinder(0.35, 0.12, Color("40a0ff")))
	holder.add_child(_label(type.display_name, (size as Vector3).y + 0.3 if size is Vector3 else 0.6))


static func _label(text: String, height: float) -> Label3D:
	var label: Label3D = BFShape.label(text, height)
	label.no_depth_test = true
	return label


static func _get_box(holder: Node3D) -> AABB:
	var result: AABB = AABB()
	var is_first: bool = true
	var back: Transform3D = holder.global_transform.affine_inverse()
	for child: Node in holder.find_children("*", "GeometryInstance3D", true, false):
		if child is Label3D or child is CPUParticles3D:
			continue
		var visual: GeometryInstance3D = child
		var box: AABB = back * visual.global_transform * visual.get_aabb()
		result = box if is_first else result.merge(box)
		is_first = false
	return result.grow(0.02) if not is_first else AABB(Vector3(-0.4, 0.0, -0.4), Vector3(0.8, 0.8, 0.8))


func get_box(object: BFObjectData) -> AABB:
	return _boxes.get(object, AABB())


func get_node_of(object: BFObjectData) -> BFLevelObject:
	return _holders[object].get_meta(&"node", null) as BFLevelObject if _holders.has(object) else null


func _show_selection() -> void:
	var boxes: Array[Array] = []
	var lines: PackedVector3Array = PackedVector3Array()
	for object: BFObjectData in selection:
		boxes.append([object.transform, get_box(object)])
		# Lines to everything this object opens or shows.
		for property: StringName in BFSuggest.OBJECT_FIELDS:
			var value: Variant = object.properties.get(property)
			for name: Variant in (value as Array if value is Array else [value]):
				var target: BFObjectData = level.find(str(name)) if name != null and not str(name).is_empty() else null
				if target != null:
					lines.append(object.transform.origin + Vector3.UP * 0.5)
					lines.append(target.transform.origin + Vector3.UP * 0.5)
	view.draw_boxes(&"objects", boxes, Color(1.0, 0.75, 0.1))
	view.draw_lines(&"links", lines, Color(0.3, 1.0, 0.6))


# --- Operations --------------------------------------------------------------------------------

func select(objects: Array[BFObjectData], add: bool = false) -> void:
	var result: Array[BFObjectData] = []
	if add:
		result.append_array(selection)
	for object: BFObjectData in objects:
		if add and objects.size() == 1 and object in result:
			result.erase(object)
		elif object not in result:
			result.append(object)
	selection = result
	_show_selection()
	selection_changed.emit()


func _set_objects(list: Array[BFObjectData], selected: Array[BFObjectData]) -> void:
	level.objects = list
	for object: BFObjectData in _holders.keys():
		if object not in list:
			_holders[object].free()
			_holders.erase(object)
			_boxes.erase(object)
	for object: BFObjectData in list:
		if not _holders.has(object):
			_show(object)
	selection = selected
	_changed()


func add(objects: Array[BFObjectData], title: String = "Place object") -> void:
	var before: Array[BFObjectData] = level.objects.duplicate()
	var after: Array[BFObjectData] = before + objects
	history.commit(title, _set_objects.bind(after, objects), _set_objects.bind(before, selection.duplicate()))


func delete_selection() -> void:
	if selection.is_empty():
		return
	var before: Array[BFObjectData] = level.objects.duplicate()
	var after: Array[BFObjectData] = before.filter(func(object: BFObjectData) -> bool: return object not in selection)
	history.commit("Delete objects", _set_objects.bind(after, [] as Array[BFObjectData]), _set_objects.bind(before, selection.duplicate()))


## Moves objects as one undo step.
func set_transforms(objects: Array[BFObjectData], after: Array[Transform3D], title: String = "Move objects", before: Array[Transform3D] = []) -> void:
	if before.is_empty():
		for object: BFObjectData in objects:
			before.append(object.transform)
	history.commit(title, _apply_transforms.bind(objects, after), _apply_transforms.bind(objects, before))


func _apply_transforms(objects: Array[BFObjectData], values: Array[Transform3D]) -> void:
	for index: int in objects.size():
		objects[index].transform = values[index]
		if _holders.has(objects[index]):
			_holders[objects[index]].transform = values[index]
	_changed()


func set_property(objects: Array[BFObjectData], property: StringName, value: Variant) -> void:
	var before: Array[Dictionary] = []
	var after: Array[Dictionary] = []
	for object: BFObjectData in objects:
		before.append(object.properties.duplicate())
		var values: Dictionary = object.properties.duplicate()
		values[property] = value
		after.append(values)
	history.commit("Change %s" % String(property).capitalize(), _apply_properties.bind(objects, after), _apply_properties.bind(objects, before))


func _apply_properties(objects: Array[BFObjectData], values: Array[Dictionary]) -> void:
	for index: int in objects.size():
		var typed: Dictionary[StringName, Variant] = {}
		typed.assign(values[index])
		objects[index].properties = typed
		_show(objects[index])
	_changed()


## Gives an object a new name and updates everything that mentions it.
func rename(object: BFObjectData, new_name: String) -> void:
	var clean: String = new_name.to_snake_case().validate_node_name()
	if clean.is_empty() or clean == object.name or level.find(clean) != null:
		return
	history.commit("Rename object", _apply_name.bind(object, clean), _apply_name.bind(object, object.name))


func _apply_name(object: BFObjectData, new_name: String) -> void:
	var old: String = object.name
	object.name = new_name
	for other: BFObjectData in level.objects:
		for property: StringName in other.properties.keys():
			if property in BFSuggest.OBJECT_FIELDS:
				other.properties[property] = _replace_name(other.properties[property], old, new_name)
	for node: BFLogicNodeData in level.logic.nodes:
		for property: StringName in node.properties.keys():
			if property in BFSuggest.OBJECT_FIELDS:
				node.properties[property] = _replace_name(node.properties[property], old, new_name)
	for objective: BFObjectiveData in level.objectives:
		if String(objective.target) == old:
			objective.target = StringName(new_name)
	_changed()


static func _replace_name(value: Variant, old: String, new_name: String) -> Variant:
	if value is Array:
		var list: Array = (value as Array).duplicate()
		for index: int in list.size():
			list[index] = _replace_name(list[index], old, new_name)
		return list
	if value is StringName and String(value as StringName) == old:
		return StringName(new_name)
	return new_name if value is String and value == old else value


func rotate_selection(degrees: float) -> void:
	if pending != null:
		pending.transform = pending.transform * Transform3D(Basis(Vector3.UP, deg_to_rad(degrees)), Vector3.ZERO)
		return
	if selection.is_empty():
		return
	var center: Vector3 = Vector3.ZERO
	for object: BFObjectData in selection:
		center += object.transform.origin / selection.size()
	if selection.size() > 1:
		center = center.snapped(Vector3(step, 0.001, step))
	var turn: Basis = Basis(Vector3.UP, deg_to_rad(degrees))
	var after: Array[Transform3D] = []
	for object: BFObjectData in selection:
		after.append(Transform3D((turn * object.transform.basis).orthonormalized(), center + turn * (object.transform.origin - center)))
	set_transforms(selection.duplicate(), after, "Turn objects")


func move_selection(offset: Vector3) -> void:
	var after: Array[Transform3D] = []
	for object: BFObjectData in selection:
		after.append(Transform3D(object.transform.basis, object.transform.origin + offset))
	if not after.is_empty():
		set_transforms(selection.duplicate(), after)


## Copies with new names. Links between the copied objects stay inside the copy.
func copy_objects(objects: Array[BFObjectData], offset: Vector3) -> Array[BFObjectData]:
	var result: Array[BFObjectData] = []
	var names: Dictionary[String, String] = {}
	var taken: BFLevelData = BFLevelData.new()
	taken.objects = level.objects.duplicate()
	for object: BFObjectData in objects:
		var copy: BFObjectData = object.duplicate(true)
		copy.name = taken.make_name(object.name.rstrip("0123456789").trim_suffix("_"))
		copy.transform.origin += offset
		names[object.name] = copy.name
		taken.objects.append(copy)
		result.append(copy)
	for copy: BFObjectData in result:
		for property: StringName in copy.properties.keys():
			if property in BFSuggest.OBJECT_FIELDS:
				for old: String in names:
					copy.properties[property] = _replace_name(copy.properties[property], old, names[old])
	return result


func duplicate_selection() -> void:
	if not selection.is_empty():
		add(copy_objects(selection, Vector3(BF.STUD * 2.0, 0.0, 0.0)), "Duplicate objects")


# --- Mouse and keyboard ------------------------------------------------------------------------

func start_placing(object: BFObjectData) -> void:
	select([] as Array[BFObjectData])
	pending = object
	if _ghost != null:
		_ghost.queue_free()
	_ghost = make_preview(object)
	_root.add_child(_ghost)
	_ghost.visible = false


func stop_placing() -> void:
	pending = null
	if _ghost != null:
		_ghost.queue_free()
		_ghost = null


## Closest object on a ray: [object, distance] or an empty array.
func cast(origin: Vector3, direction: Vector3, solid_only: bool = false) -> Array:
	var best: Array = []
	for object: BFObjectData in level.objects:
		if solid_only and object in selection:
			continue
		var back: Transform3D = object.transform.affine_inverse()
		var hit: Variant = get_box(object).intersects_ray(back * origin, back.basis * direction)
		if hit == null:
			continue
		if solid_only and (_holders[object].find_children("*", "CollisionShape3D", true, false).is_empty()):
			continue
		var distance: float = origin.distance_to(object.transform * (hit as Vector3))
		# Being inside a large area does not count as pointing at it.
		if get_box(object).has_point(back * origin) or (not best.is_empty() and distance >= float(best[1])):
			continue
		best = [object, distance]
	return best


## Where something stands when the mouse points at it: on the ground, on bricks or on an object.
func find_place(point: Vector2) -> Vector3:
	var ray: Array[Vector3] = view.get_ray(point)
	var result: Vector3 = Vector3.ZERO
	var distance: float = INF
	var ground: Variant = view.get_plane_point(point)
	if ground != null:
		result = ground
		distance = ray[0].distance_to(result)
	var brick: BFBrickPicker.Hit = picker.cast(ray[0], ray[1]) if picker != null else null
	if brick != null and brick.distance < distance + 0.01:
		result = Vector3(brick.point.x, picker.bricks.get_brick_aabb(brick.brick).end.y, brick.point.z)
		distance = brick.distance
	var object: Array = cast(ray[0], ray[1], true)
	if not object.is_empty() and float(object[1]) < distance + 0.01:
		var hit: Vector3 = ray[0] + ray[1] * float(object[1])
		var node: BFLevelObject = get_node_of(object[0] as BFObjectData)
		var size: Variant = node.get(&"size") if node != null else null
		var top: float = size.y if size is Vector3 else (get_box(object[0] as BFObjectData).end.y - 0.02)
		result = Vector3(hit.x, (object[0] as BFObjectData).transform.origin.y + top, hit.z)
	return Vector3(snappedf(result.x, step * 0.5), result.y, snappedf(result.z, step * 0.5))


func _on_input(event: InputEvent) -> void:
	if not is_active or level == null:
		return
	if event is InputEventMouseMotion:
		_on_motion(event as InputEventMouseMotion)
	elif event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		var click: InputEventMouseButton = event
		if click.pressed:
			_on_press(click)
		else:
			_on_release(click)
	elif event is InputEventKey and event.is_pressed():
		if handle_key(event as InputEventKey):
			view.accept_event()


func _on_press(click: InputEventMouseButton) -> void:
	if pending != null:
		var object: BFObjectData = pending
		object.transform.origin = find_place(click.position)
		var next: BFObjectData = object.duplicate(true)
		stop_placing()
		add([object] as Array[BFObjectData])
		if click.shift_pressed:
			next.name = level.make_name(next.name.rstrip("0123456789").trim_suffix("_"))
			start_placing(next)
		return
	var ray: Array[Vector3] = view.get_ray(click.position)
	var found: Array = cast(ray[0], ray[1])
	if found.is_empty():
		_box_start = click.position
		if not click.shift_pressed:
			select([] as Array[BFObjectData])
		return
	var object: BFObjectData = found[0]
	if object not in selection or click.shift_pressed:
		select([object] as Array[BFObjectData], click.shift_pressed)
	_drag_from = ray[0] + ray[1] * float(found[1])
	_drag_lift = 0.0
	_drag_starts.clear()
	for item: BFObjectData in selection:
		_drag_starts.append(item.transform)


func _on_motion(motion: InputEventMouseMotion) -> void:
	if pending != null and _ghost != null:
		pending.transform.origin = find_place(motion.position)
		_ghost.visible = true
		_ghost.transform = pending.transform
		return
	if _drag_from == null or selection.size() != _drag_starts.size():
		return
	var from: Vector3 = _drag_from
	var offset: Vector3 = Vector3.UP * _drag_lift
	if motion.alt_pressed:
		_drag_lift -= motion.relative.y * view.distance * 0.0018
		offset = selection[0].transform.origin - _drag_starts[0].origin
		offset.y = _drag_lift
	else:
		var point: Variant = view.get_plane_point(motion.position, from.y)
		if point != null:
			offset += Vector3((point as Vector3).x - from.x, 0.0, (point as Vector3).z - from.z)
	var snapped: Vector3 = offset.snapped(Vector3(step, BF.PLATE, step))
	for index: int in selection.size():
		selection[index].transform = Transform3D(_drag_starts[index].basis, _drag_starts[index].origin + snapped)
		_holders[selection[index]].transform = selection[index].transform
	_show_selection()
	status_changed.emit("Move %s" % snapped)


func _on_release(click: InputEventMouseButton) -> void:
	if _drag_from != null:
		_drag_from = null
		if not selection.is_empty() and selection.size() == _drag_starts.size() and selection[0].transform != _drag_starts[0]:
			var after: Array[Transform3D] = []
			for object: BFObjectData in selection:
				after.append(object.transform)
			set_transforms(selection.duplicate(), after, "Move objects", _drag_starts.duplicate())
	if _box_start != Vector2.INF:
		var box: Rect2 = Rect2(_box_start, Vector2.ZERO).expand(click.position)
		_box_start = Vector2.INF
		if box.get_area() > 60.0:
			var found: Array[BFObjectData] = []
			for object: BFObjectData in level.objects:
				if box.has_point(view.to_screen(object.transform.origin)):
					found.append(object)
			select(found, click.shift_pressed)


func handle_key(key: InputEventKey) -> bool:
	if key.ctrl_pressed or key.meta_pressed:
		match key.keycode:
			KEY_C:
				clipboard = selection.duplicate()
			KEY_V:
				if not clipboard.is_empty():
					add(copy_objects(clipboard, Vector3(BF.STUD * 2.0, 0.0, 0.0)), "Paste objects")
			KEY_D:
				duplicate_selection()
			KEY_A:
				select(level.objects.duplicate())
			_:
				return false
		return true
	var direction: Dictionary = {KEY_LEFT: Vector3.LEFT, KEY_RIGHT: Vector3.RIGHT, KEY_UP: Vector3.FORWARD, KEY_DOWN: Vector3.BACK}
	if direction.has(key.keycode):
		move_selection((Basis(Vector3.UP, snappedf(view.yaw, PI * 0.5)) * (direction[key.keycode] as Vector3)).round() * step)
		return true
	match key.keycode:
		KEY_R:
			rotate_selection(15.0 if key.shift_pressed else 90.0)
		KEY_DELETE, KEY_BACKSPACE:
			delete_selection()
		KEY_ESCAPE:
			stop_placing()
			select([] as Array[BFObjectData])
		KEY_PAGEUP:
			move_selection(Vector3.UP * BF.PLATE * (1.0 if key.shift_pressed else 3.0))
		KEY_PAGEDOWN:
			move_selection(Vector3.DOWN * BF.PLATE * (1.0 if key.shift_pressed else 3.0))
		KEY_F:
			focus()
		_:
			return false
	return true


func focus() -> void:
	var box: AABB = AABB()
	var list: Array[BFObjectData] = selection if not selection.is_empty() else level.objects
	for index: int in list.size():
		var item: AABB = list[index].transform * get_box(list[index])
		box = item if index == 0 else box.merge(item)
	view.focus_on(box)


func set_active(active: bool) -> void:
	is_active = active
	if not active:
		stop_placing()
