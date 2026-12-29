@tool
class_name BFEditor3DView
extends SubViewportContainer
## 3D view of the BrickForge editors. Right mouse turns, middle mouse moves, the wheel zooms.
## Hold the right button and press W, A, S, D, Q, E to fly. The free camera flies without the button and turns on the spot.

## Unhandled input for the active tool.
signal tool_input(event: InputEvent)

var viewport: SubViewport = SubViewport.new()
var camera: Camera3D = Camera3D.new()
## Content of the edited thing.
var root: Node3D = Node3D.new()
var pivot: Vector3 = Vector3.UP
var yaw: float = 0.6
var pitch: float = 0.5
var distance: float = 9.0
## The camera flies through the scene instead of turning around a point.
var is_free: bool = false
## Speed of the free camera in meters per second. The wheel changes it.
var fly_speed: float = 6.0

var _environment: Node3D = Node3D.new()
var _grid: MeshInstance3D
var _lines: Dictionary[StringName, MeshInstance3D] = {}
var _is_turning: bool = false
var _is_panning: bool = false
var _camera_button: Button = Button.new()
var _hint: Label = Label.new()

const FLY_KEYS: Dictionary[Key, Vector3] = {
	KEY_W: Vector3.FORWARD, KEY_S: Vector3.BACK, KEY_A: Vector3.LEFT, KEY_D: Vector3.RIGHT, KEY_E: Vector3.UP, KEY_Q: Vector3.DOWN,
}


func _init() -> void:
	stretch = true
	focus_mode = Control.FOCUS_ALL
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	custom_minimum_size = Vector2(320.0, 240.0)
	viewport.own_world_3d = true
	viewport.msaa_3d = Viewport.MSAA_4X
	viewport.handle_input_locally = false
	add_child(viewport)
	viewport.add_child(_environment)
	viewport.add_child(root)
	viewport.add_child(camera)
	camera.fov = 50.0
	camera.far = 600.0
	_grid = _make_grid()
	viewport.add_child(_grid)
	set_lighting("day")
	update_camera()
	_camera_button.text = "Free camera"
	_camera_button.toggle_mode = true
	_camera_button.focus_mode = Control.FOCUS_NONE
	_camera_button.tooltip_text = "On: W, A, S, D, Q and E fly, the right mouse button looks around, the wheel sets the speed, Shift is faster.\nOff: the camera turns around a point."
	_camera_button.toggled.connect(set_free)
	add_child(_camera_button)
	_hint.modulate.a = 0.7
	_hint.visible = false
	add_child(_hint)
	resized.connect(_place_button)
	_camera_button.resized.connect(_place_button)


func _place_button() -> void:
	_camera_button.position = Vector2(size.x - _camera_button.size.x - 6.0, 6.0)
	_hint.position = Vector2(10.0, 8.0)


## Hides the button in small previews.
func set_camera_button_visible(shown: bool) -> void:
	_camera_button.visible = shown


## Switches between the free camera and the one that turns around a point. The picture stays the same.
func set_free(on: bool) -> void:
	is_free = on
	_camera_button.set_pressed_no_signal(on)
	_hint.visible = on
	_show_speed()
	if on and is_inside_tree():
		grab_focus()


func _show_speed() -> void:
	_hint.text = "WASD fly · Q/E down, up · right mouse looks · wheel: speed %.1f" % fly_speed


func set_lighting(preset: String, fog: float = 0.0) -> void:
	for child: Node in _environment.get_children():
		child.free()
	_environment.add_child(BFLighting.make_environment(preset, fog))
	_environment.add_child(BFLighting.make_sun(preset))


func set_grid_height(height: float) -> void:
	_grid.position.y = height + 0.002


func set_grid_visible(shown: bool) -> void:
	_grid.visible = shown


func update_camera() -> void:
	pitch = clampf(pitch, -1.5, 1.5)
	distance = clampf(distance, 0.6, 250.0)
	var basis_now: Basis = Basis.from_euler(Vector3(-pitch, yaw, 0.0))
	camera.transform = Transform3D(basis_now, pivot + basis_now.z * distance)


## Shows a box completely.
func focus_on(box: AABB) -> void:
	pivot = box.get_center()
	distance = maxf(box.size.length() * 1.4, 2.5)
	update_camera()


## [origin, direction] below a point of this control.
func get_ray(point: Vector2) -> Array[Vector3]:
	return [camera.project_ray_origin(point), camera.project_ray_normal(point)]


## Point on a horizontal plane, or null when the ray misses it.
func get_plane_point(point: Vector2, height: float = 0.0) -> Variant:
	var ray: Array[Vector3] = get_ray(point)
	return Plane(Vector3.UP, height).intersects_ray(ray[0], ray[1])


func to_screen(point: Vector3) -> Vector2:
	return camera.unproject_position(point) if not camera.is_position_behind(point) else Vector2(-9999.0, -9999.0)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var click: InputEventMouseButton = event
		if click.pressed:
			grab_focus()
		match click.button_index:
			MOUSE_BUTTON_RIGHT:
				_is_turning = click.pressed
			MOUSE_BUTTON_MIDDLE:
				_is_panning = click.pressed
			MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN:
				if click.pressed and is_free:
					fly_speed = clampf(fly_speed * (1.2 if click.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / 1.2), 0.5, 80.0)
					_show_speed()
					accept_event()
					return
				if click.pressed and not (click.ctrl_pressed or click.shift_pressed):
					distance *= 0.88 if click.button_index == MOUSE_BUTTON_WHEEL_UP else 1.14
					update_camera()
					accept_event()
					return
	elif event is InputEventMouseMotion:
		var motion: InputEventMouseMotion = event
		if _is_turning:
			var eye: Vector3 = camera.position
			yaw -= motion.relative.x * (0.004 if is_free else 0.006)
			pitch += motion.relative.y * (0.004 if is_free else 0.006)
			update_camera()
			if is_free:
				# Looks around on the spot.
				pivot += eye - camera.position
				update_camera()
		elif _is_panning:
			var step: float = distance * 0.0016
			pivot += (-camera.basis.x * motion.relative.x + camera.basis.y * motion.relative.y) * step
			update_camera()
	if event is InputEventKey and (_is_turning or (is_free and _is_fly_key(event as InputEventKey))):
		accept_event()
		return
	tool_input.emit(event)


func _process(delta: float) -> void:
	if not (_is_turning or is_free) or not has_focus() or Input.is_key_pressed(KEY_CTRL) or Input.is_key_pressed(KEY_META):
		return
	var move: Vector3 = Vector3.ZERO
	for key: Key in FLY_KEYS:
		if Input.is_key_pressed(key):
			move += FLY_KEYS[key]
	fly(move, delta, Input.is_key_pressed(KEY_SHIFT))


static func _is_fly_key(key: InputEventKey) -> bool:
	return FLY_KEYS.has(key.keycode) and not key.ctrl_pressed and not key.alt_pressed and not key.meta_pressed


## [param move] is seen from the camera: -Z is forward.
func fly(move: Vector3, delta: float, fast: bool = false) -> void:
	if move != Vector3.ZERO:
		var speed: float = fly_speed * (3.0 if fast else 1.0) if is_free else maxf(distance, 4.0)
		pivot += camera.basis * move * delta * speed
		update_camera()


## Draws boxes as lines. Each entry is [transform, AABB]. An empty list removes them.
func draw_boxes(id: StringName, boxes: Array[Array], color: Color) -> void:
	var points: PackedVector3Array = PackedVector3Array()
	for entry: Array in boxes:
		var place: Transform3D = entry[0]
		var box: AABB = (entry[1] as AABB).grow(0.015)
		var corners: Array[Vector3] = []
		for index: int in 8:
			corners.append(place * box.get_endpoint(index))
		for pair: Vector2i in [Vector2i(0, 1), Vector2i(2, 3), Vector2i(4, 5), Vector2i(6, 7), Vector2i(0, 2), Vector2i(1, 3), Vector2i(4, 6), Vector2i(5, 7), Vector2i(0, 4), Vector2i(1, 5), Vector2i(2, 6), Vector2i(3, 7)] as Array[Vector2i]:
			points.append(corners[pair.x])
			points.append(corners[pair.y])
	draw_lines(id, points, color)


func draw_lines(id: StringName, points: PackedVector3Array, color: Color) -> void:
	if not _lines.has(id):
		var node: MeshInstance3D = MeshInstance3D.new()
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		viewport.add_child(node)
		_lines[id] = node
	if points.is_empty():
		_lines[id].mesh = null
		return
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = color
	material.no_depth_test = true
	material.render_priority = 10
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	var mesh: ArrayMesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_LINES, arrays)
	mesh.surface_set_material(0, material)
	_lines[id].mesh = mesh


static func _make_grid() -> MeshInstance3D:
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2(200.0, 200.0)
	var shader: Shader = Shader.new()
	shader.code = """shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
varying vec3 place;
void vertex() { place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float line(vec2 at, float size, float width) {
	vec2 cell = at / size;
	vec2 near = abs(fract(cell - 0.5) - 0.5) / fwidth(cell);
	return 1.0 - min(min(near.x, near.y) / width, 1.0);
}
void fragment() {
	float fade = 1.0 - smoothstep(12.0, 60.0, length(VERTEX));
	float small = line(place.xz, 0.4, 1.0) * 0.16 * (1.0 - smoothstep(8.0, 25.0, length(VERTEX)));
	float big = line(place.xz, 3.2, 1.3) * 0.4;
	vec3 tint = vec3(0.05);
	if (abs(place.z) < 0.03) { tint = vec3(0.9, 0.2, 0.2); }
	if (abs(place.x) < 0.03) { tint = vec3(0.2, 0.3, 0.95); }
	ALBEDO = tint;
	ALPHA = max(small, big) * fade;
}"""
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = shader
	var node: MeshInstance3D = MeshInstance3D.new()
	node.mesh = plane
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node
