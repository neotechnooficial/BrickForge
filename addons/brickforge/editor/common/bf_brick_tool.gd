@tool
class_name BFBrickTool
extends Node
## All brick editing: placing, selecting, moving, turning, painting, copying. Used by the Prop Creator and the Level Editor.

signal bricks_changed
signal selection_changed
## Text for the status line.
signal status_changed(text: String)

signal mode_changed

## PAINT colors whole bricks, DRAW paints on their surface.
enum Mode { SELECT, PLACE, PAINT, DRAW }

## Shared by all brick editors.
static var clipboard: BFBrickSet

var bricks: BFBrickSet
var history: BFEditHistory
var view: BFEditor3DView
var picker: BFBrickPicker
var brick_view: BFBrickView
var is_active: bool = true
## Pen, bucket and other tools for the mode DRAW.
var brush: BFPaintBrush = BFPaintBrush.new()

var mode: Mode = Mode.SELECT
var part_id: String = "3001"
var color: int = 4
## Moving group that new bricks join.
var group: int = 0
var turn: Basis = Basis.IDENTITY
var step: float = BF.STUD
var use_studs: bool = true
## Also places a mirrored copy on the other side of the YZ plane.
var mirror: bool = false
var selection: PackedInt32Array = PackedInt32Array()

## A set that is placed instead of a single part: a copied selection or another prop.
var stamp: BFBrickSet

var _ghost: Node3D
var _ghost_place: Variant = null
var _drag_from: Variant = null
var _drag_state: Array = []
var _drag_offset: Vector3 = Vector3.ZERO
var _box_start: Vector2 = Vector2.INF
var _last_hit: BFBrickPicker.Hit


func _init() -> void:
	brush.color = Color("c91a09")
	brush.tool = BFPaintBrush.Tool.PEN
	brush.find_parts = _find_paint_parts
	brush.painted.connect(_on_painted)


func setup(brick_set: BFBrickSet, edit_history: BFEditHistory, target_view: BFEditor3DView) -> void:
	bricks = brick_set
	history = edit_history
	view = target_view
	picker = BFBrickPicker.new(bricks)
	if brick_view == null:
		brick_view = BFBrickView.new()
		view.root.add_child(brick_view)
		view.tool_input.connect(_on_input)
		brush.mirror_space = view.root
	brick_view.bricks = bricks
	selection.clear()
	_changed()


func _changed() -> void:
	picker.mark_dirty()
	brick_view.refresh()
	_show_selection()
	bricks_changed.emit()


## Runs [param change] on the bricks as one undo step.
func edit(title: String, change: Callable, new_selection: Callable = Callable()) -> void:
	var before: Array = bricks.get_state()
	var old_selection: PackedInt32Array = selection
	change.call()
	var after: Array = bricks.get_state()
	var selected: PackedInt32Array = new_selection.call() if new_selection.is_valid() else selection
	_commit(title, before, after, old_selection, selected)


func _commit(title: String, before: Array, after: Array, old_selection: PackedInt32Array, new_selection: PackedInt32Array) -> void:
	history.commit(title, _restore.bind(after, new_selection), _restore.bind(before, old_selection))


func _restore(state: Array, selected: PackedInt32Array) -> void:
	bricks.set_state(state)
	selection = selected
	_changed()
	selection_changed.emit()


# --- Painting on the surface -------------------------------------------------------------------

func _find_paint_parts(origin: Vector3, direction: Vector3) -> Array[BFPaintPart]:
	var hit: BFBrickPicker.Hit = picker.cast(origin, direction)
	var part: BFPaintPart = brick_view.get_paint_part(hit.brick) if hit != null else null
	var result: Array[BFPaintPart] = []
	if part != null:
		result.append(part)
	return result


func _on_painted(changes: Dictionary[String, Array]) -> void:
	edit("Paint on bricks", func() -> void:
		for change: Array in changes.values():
			var index: int = str((change[0] as BFPaintPart).id).to_int()
			bricks.set_paint(index, BFBrickPaint.with_art(bricks.get_paint(index), change[1] as StringName, change[2] as BFPrintArt)))


## Removes everything that was painted on the selected bricks, or on all bricks when none is selected.
func clear_paint() -> void:
	edit("Remove paint", func() -> void:
		for index: int in selection if not selection.is_empty() else PackedInt32Array(range(bricks.size())):
			bricks.set_paint(index, null))


## Moves the selection, so that [method get_position] is this place.
func set_position(place: Vector3) -> void:
	var offset: Vector3 = place - get_position()
	if not selection.is_empty() and not offset.is_zero_approx():
		move_selection(offset)


## The middle of the selection on X and Z, and its lowest point on Y. A brick on the ground has the height 0.
func get_position() -> Vector3:
	var box: AABB = get_selection_aabb()
	return Vector3(box.get_center().x, box.position.y, box.get_center().z)


# --- Selection ---------------------------------------------------------------------------------

func select(indices: PackedInt32Array, add: bool = false) -> void:
	var result: Dictionary[int, bool] = {}
	if add:
		for index: int in selection:
			result[index] = true
	for index: int in indices:
		if add and indices.size() == 1 and result.has(index):
			for member: int in _with_cluster(index):
				result.erase(member)
			continue
		for member: int in _with_cluster(index):
			result[member] = true
	selection = PackedInt32Array(result.keys())
	selection.sort()
	_show_selection()
	selection_changed.emit()


func select_all() -> void:
	var all: PackedInt32Array = PackedInt32Array(range(bricks.size()))
	select(all)


func _with_cluster(index: int) -> PackedInt32Array:
	var cluster: int = bricks.get_cluster(index)
	if cluster == 0:
		return PackedInt32Array([index])
	var result: PackedInt32Array = PackedInt32Array()
	for other: int in bricks.clusters.size():
		if bricks.clusters[other] == cluster:
			result.append(other)
	return result


func get_selection_aabb() -> AABB:
	var box: AABB = AABB()
	for index: int in selection.size():
		var part_box: AABB = bricks.get_brick_aabb(selection[index])
		box = part_box if index == 0 else box.merge(part_box)
	return box


func _show_selection() -> void:
	var boxes: Array[Array] = []
	for index: int in selection:
		if index < bricks.size() and bricks.get_part(index) != null and boxes.size() < 400:
			boxes.append([bricks.get_transform(index), bricks.get_part(index).body])
	view.draw_boxes(&"bricks", boxes, Color(1.0, 0.75, 0.1))


# --- Operations --------------------------------------------------------------------------------

func add_brick(part: String, brick_color: int, place: Transform3D) -> void:
	edit("Place brick", func() -> void:
		bricks.add(part, brick_color, place, group)
		if mirror:
			var other: Transform3D = mirrored(place, part)
			if not other.is_equal_approx(place):
				bricks.add(part, brick_color, other, group))


func add_set(other: BFBrickSet, place: Transform3D) -> void:
	var first: int = bricks.size()
	edit("Place bricks", func() -> void:
		bricks.append_set(other, place)
		for index: int in range(first, bricks.size()):
			bricks.set_group(index, group),
		func() -> PackedInt32Array: return PackedInt32Array(range(first, bricks.size())))


func delete_selection() -> void:
	if selection.is_empty():
		return
	edit("Delete bricks", func() -> void:
		for at: int in range(selection.size() - 1, -1, -1):
			bricks.remove(selection[at]),
		func() -> PackedInt32Array: return PackedInt32Array())


func move_selection(offset: Vector3) -> void:
	transform_selection("Move bricks", Transform3D(Basis.IDENTITY, offset))


func transform_selection(title: String, change: Transform3D) -> void:
	if not selection.is_empty():
		edit(title, func() -> void:
			for index: int in selection:
				bricks.set_transform(index, change * bricks.get_transform(index)))


## Turns around the middle of the selection and keeps it on the stud grid.
func rotate_selection(axis: Vector3, angle: float) -> void:
	if selection.is_empty():
		turn = (Basis(axis, angle) * turn).orthonormalized()
		_update_ghost()
		return
	var box: AABB = get_selection_aabb()
	var center: Vector3 = box.get_center()
	var rotation_step: Basis = Basis(axis, angle)
	var change: Transform3D = Transform3D(rotation_step, center - rotation_step * center)
	if is_equal_approx(fposmod(angle, PI * 0.5), 0.0) or is_equal_approx(fposmod(angle, PI * 0.5), PI * 0.5):
		var turned: AABB = change * box
		var wanted: Vector3 = turned.position.snapped(Vector3(step, BF.PLATE, step))
		if absf(axis.y) > 0.9:
			wanted.y = turned.position.y
		change.origin += wanted - turned.position
	transform_selection("Turn bricks", change)


func paint(indices: PackedInt32Array, new_color: int) -> void:
	edit("Paint bricks", func() -> void:
		for index: int in indices:
			bricks.set_color(index, new_color))


func set_group_of_selection(new_group: int) -> void:
	edit("Assign to moving group", func() -> void:
		for index: int in selection:
			bricks.set_group(index, new_group))


func cluster_selection(together: bool) -> void:
	edit("Group bricks" if together else "Ungroup bricks", func() -> void:
		var cluster: int = bricks.get_next_cluster() if together else 0
		for index: int in selection:
			bricks.set_cluster(index, cluster))


func copy() -> void:
	if not selection.is_empty():
		clipboard = bricks.pick(selection)


## The copy hangs on the mouse until it is placed.
func paste() -> void:
	if clipboard != null:
		start_stamp(clipboard)


func duplicate_selection(offset: Vector3) -> void:
	add_set(bricks.pick(selection), Transform3D(Basis.IDENTITY, offset))


## Copies the selection several times, for fences, stairs and walls.
func repeat_selection(offset: Vector3, times: int) -> void:
	var piece: BFBrickSet = bricks.pick(selection)
	edit("Repeat bricks", func() -> void:
		for number: int in range(1, times + 1):
			bricks.append_set(piece, Transform3D(Basis.IDENTITY, offset * number)))


## Adds a mirrored copy of the selection on the other side of the YZ plane.
func mirror_selection() -> void:
	var piece: BFBrickSet = bricks.pick(selection)
	edit("Mirror bricks", func() -> void:
		for index: int in piece.size():
			bricks.add(piece.get_part_id(index), piece.colors[index], mirrored(piece.get_transform(index), piece.get_part_id(index)), piece.groups[index]))


## Mirrors the place of a part. Bricks look the same from both sides, so turning them is enough.
static func mirrored(place: Transform3D, part_name: String) -> Transform3D:
	var flip: Basis = Basis.from_scale(Vector3(-1.0, 1.0, 1.0))
	var turned: Basis = flip * place.basis * flip
	var part: BFPart = BFParts.get_part(part_name)
	var center: Vector3 = part.body.get_center() if part != null else Vector3.ZERO
	var wanted: Vector3 = flip * (place * center)
	return Transform3D(turned, wanted - turned * center)


## Fills a box with a brick pattern.
func fill(box: AABB, fill_color: Color) -> void:
	add_set(BFBrickFiller.fill(box.size, fill_color), Transform3D(Basis.IDENTITY, Vector3(box.get_center().x, box.position.y, box.get_center().z)))


# --- Mouse and keyboard ------------------------------------------------------------------------

func set_mode(new_mode: Mode) -> void:
	mode = new_mode
	stamp = null
	_rebuild_ghost()
	mode_changed.emit()


func set_part(id: String) -> void:
	part_id = id
	select(PackedInt32Array())
	set_mode(Mode.PLACE)


func set_color(code: int) -> void:
	color = code
	if mode == Mode.DRAW:
		brush.set_color(BFBrickColors.get_color(code))
	if mode == Mode.SELECT and not selection.is_empty():
		paint(selection, code)
	_rebuild_ghost()


func start_stamp(brick_set: BFBrickSet) -> void:
	select(PackedInt32Array())
	mode = Mode.PLACE
	stamp = brick_set
	_rebuild_ghost()
	mode_changed.emit()


func _rebuild_ghost() -> void:
	if _ghost != null:
		_ghost.queue_free()
		_ghost = null
	_ghost_place = null
	if mode != Mode.PLACE or view == null:
		return
	if stamp != null:
		_ghost = BFBrickBaker.make_node(stamp, PackedInt32Array(), false)
	else:
		_ghost = BFBrickBaker.make_part_node(part_id, BFBrickColors.get_color(color))
	for node: Node in [_ghost] + _ghost.find_children("*", "MeshInstance3D", true, false):
		if node is GeometryInstance3D:
			(node as GeometryInstance3D).transparency = 0.35
	view.root.add_child(_ghost)
	_ghost.visible = false


func _get_ghost_body() -> AABB:
	if stamp != null:
		return stamp.get_aabb()
	var part: BFPart = BFParts.get_part(part_id)
	return part.body if part != null else AABB(Vector3.ONE * -0.2, Vector3.ONE * 0.4)


## What the mouse points at: a brick or the ground.
func hit_test(point: Vector2) -> BFBrickPicker.Hit:
	var ray: Array[Vector3] = view.get_ray(point)
	var hit: BFBrickPicker.Hit = picker.cast(ray[0], ray[1])
	var ground: Variant = view.get_plane_point(point)
	if ground != null and (hit == null or ray[0].distance_to(ground as Vector3) < hit.distance):
		var floor_hit: BFBrickPicker.Hit = BFBrickPicker.Hit.new()
		floor_hit.point = ground
		return floor_hit
	return hit


func _update_ghost() -> void:
	if _ghost == null:
		return
	_ghost.visible = _last_hit != null
	if _last_hit == null:
		_ghost_place = null
		return
	var place: Transform3D = BFBrickSnap.place(_get_ghost_body(), turn, _last_hit, bricks, step, use_studs)
	_ghost_place = place
	_ghost.transform = place
	# Not in one line with "if … else []": Godot forgets the type of the empty array there.
	var boxes: Array[Array] = []
	if not picker.find_overlaps(place * _get_ghost_body()).is_empty():
		boxes.append([place, _get_ghost_body()])
	view.draw_boxes(&"ghost", boxes, Color.RED)


func _on_input(event: InputEvent) -> void:
	if not is_active or bricks == null:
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
	if mode == Mode.DRAW:
		brush.press(view, click.position)
		return
	var hit: BFBrickPicker.Hit = hit_test(click.position)
	match mode:
		Mode.PLACE:
			_last_hit = hit
			_update_ghost()
			if _ghost_place != null:
				if stamp != null:
					add_set(stamp, _ghost_place as Transform3D)
				else:
					add_brick(part_id, color, _ghost_place as Transform3D)
				_last_hit = hit_test(click.position)
				_update_ghost()
		Mode.PAINT:
			if hit != null and hit.brick >= 0:
				if click.alt_pressed:
					set_color(bricks.colors[hit.brick])
				else:
					paint(_with_cluster(hit.brick), color)
		Mode.SELECT:
			if hit == null or hit.brick < 0:
				_box_start = click.position
				if not click.shift_pressed:
					select(PackedInt32Array())
				return
			if hit.brick not in selection or click.shift_pressed:
				select(PackedInt32Array([hit.brick]), click.shift_pressed)
			_drag_from = hit.point
			_drag_state = bricks.get_state()
			_drag_offset = Vector3.ZERO


func _on_motion(motion: InputEventMouseMotion) -> void:
	if mode == Mode.DRAW:
		brush.drag(motion.position)
		return
	if mode == Mode.PLACE:
		_last_hit = hit_test(motion.position)
		_update_ghost()
		return
	if _drag_from != null and not selection.is_empty():
		_drag(motion)


## Moves along the ground, or up and down with Alt.
func _drag(motion: InputEventMouseMotion) -> void:
	var from: Vector3 = _drag_from
	var offset: Vector3 = _drag_offset
	if motion.alt_pressed:
		offset.y -= motion.relative.y * view.distance * 0.0018
		_drag_offset = offset
	else:
		var point: Variant = view.get_plane_point(motion.position, from.y)
		if point == null:
			return
		offset = Vector3((point as Vector3).x - from.x, offset.y, (point as Vector3).z - from.z)
		_drag_offset = offset
	var snapped: Vector3 = offset.snapped(Vector3(step, BF.PLATE, step))
	bricks.set_state(_drag_state)
	for index: int in selection:
		var place: Transform3D = bricks.get_transform(index)
		place.origin += snapped
		bricks.set_transform(index, place)
	brick_view.refresh()
	_show_selection()
	status_changed.emit("Move %s" % snapped)


func _on_release(click: InputEventMouseButton) -> void:
	brush.release()
	if _drag_from != null:
		_drag_from = null
		var after: Array = bricks.get_state()
		if after[4] != _drag_state[4]:
			_commit("Move bricks", _drag_state, after, selection, selection)
	if _box_start != Vector2.INF:
		var box: Rect2 = Rect2(_box_start, Vector2.ZERO).expand(click.position)
		_box_start = Vector2.INF
		if box.get_area() > 60.0:
			var found: PackedInt32Array = PackedInt32Array()
			for index: int in bricks.size():
				if box.has_point(view.to_screen(bricks.get_brick_aabb(index).get_center())):
					found.append(index)
			select(found, click.shift_pressed)


## Shortcuts. Returns true when the key was used.
func handle_key(key: InputEventKey) -> bool:
	var small: bool = key.shift_pressed
	if key.ctrl_pressed or key.meta_pressed:
		match key.keycode:
			KEY_C:
				copy()
			KEY_X:
				copy()
				delete_selection()
			KEY_V:
				paste()
			KEY_A:
				select_all()
			KEY_D:
				duplicate_selection(Vector3(step, 0.0, 0.0))
			KEY_G:
				cluster_selection(not small)
			_:
				return false
		return true
	var angle: float = deg_to_rad(15.0 if small else 90.0)
	match key.keycode:
		KEY_R:
			rotate_selection(Vector3.UP, angle)
		KEY_T:
			rotate_selection(Vector3.RIGHT, angle)
		KEY_Y:
			rotate_selection(Vector3.BACK, angle)
		KEY_DELETE, KEY_BACKSPACE:
			delete_selection()
		KEY_ESCAPE:
			set_mode(Mode.SELECT)
			select(PackedInt32Array())
		KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN:
			_nudge(key.keycode, step * (0.5 if small else 1.0))
		KEY_PAGEUP:
			move_selection(Vector3.UP * (BF.PLATE if small else BF.BRICK))
		KEY_PAGEDOWN:
			move_selection(Vector3.DOWN * (BF.PLATE if small else BF.BRICK))
		KEY_F:
			view.focus_on(get_selection_aabb() if not selection.is_empty() else bricks.get_aabb())
		_:
			return false
	return true


## Arrow keys follow the view.
func _nudge(keycode: Key, amount: float) -> void:
	var direction: Vector3 = {KEY_LEFT: Vector3.LEFT, KEY_RIGHT: Vector3.RIGHT, KEY_UP: Vector3.FORWARD, KEY_DOWN: Vector3.BACK}[keycode]
	var turned: Vector3 = Basis(Vector3.UP, snappedf(view.yaw, PI * 0.5)) * direction
	move_selection(turned.round() * amount)


func set_active(active: bool) -> void:
	is_active = active
	if not active:
		set_mode(Mode.SELECT)
		view.draw_boxes(&"ghost", [] as Array[Array], Color.RED)
