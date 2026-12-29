@tool
class_name BFStudCounterWidget
extends BFWidget
## Rolling stud number next to a spinning stud, the same as in levels. An icon can replace the stud.

@export var value: int = 0
## Your own picture. Empty shows the spinning stud.
@export var icon: Texture2D
## Color of the stud.
@export var color: Color = Color("c8ced8")
## Seconds for one turn of the stud. 0 stands still.
@export_range(0.0, 20.0, 0.1) var spin_seconds: float = 2.0
@export_range(6, 120) var font_size: int = 28
## Seconds until the shown number has caught up.
@export_range(0.0, 3.0, 0.05) var roll_seconds: float = 0.4

var _shown: float = 0.0
var _label: Label = Label.new()
var _viewport: SubViewport
var _stud: MeshInstance3D
var _turn: float = 0.6


func _build() -> void:
	_shown = value
	_label.position = Vector2(size.y if size.y > 0.0 else 40.0, 0.0)
	_label.add_theme_font_size_override(&"font_size", font_size)
	add_child(_label)


func _refresh(delta: float) -> void:
	_shown = move_toward(_shown, value, maxf(absf(value - _shown) * delta / maxf(roll_seconds * 0.3, 0.001), 1.0))
	_label.text = BFBinding.group_digits(roundi(_shown))
	_label.position.x = size.y + 6.0
	_label.size.y = size.y
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_update_stud(delta)
	queue_redraw()


func _update_stud(delta: float) -> void:
	if icon != null:
		if _viewport != null:
			_viewport.queue_free()
			_viewport = null
		return
	if _viewport == null:
		_make_stud()
	# As sharp as the screen allows.
	var pixels: int = clampi(ceili(size.y * absf(get_screen_transform().get_scale().y)), 32, 512)
	if _viewport.size.x != pixels:
		_viewport.size = Vector2i(pixels, pixels)
	var material: StandardMaterial3D = _stud.material_override as StandardMaterial3D
	if material == null or material.albedo_color != color:
		_stud.material_override = BFStudKind.make_material(color)
	if spin_seconds > 0.0:
		_turn = fmod(_turn + delta * TAU / spin_seconds, TAU)
	_stud.basis = Basis(Vector3.UP, _turn) * Basis(Vector3.RIGHT, PI * 0.5)


## A small world of its own with one stud, so nothing of the level is in the picture.
func _make_stud() -> void:
	_viewport = SubViewport.new()
	_viewport.own_world_3d = true
	_viewport.transparent_bg = true
	_viewport.msaa_3d = Viewport.MSAA_4X
	_viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	add_child(_viewport)
	_stud = MeshInstance3D.new()
	_stud.mesh = BFStudKind.get_mesh()
	_viewport.add_child(_stud)
	var light: DirectionalLight3D = DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-40.0, -30.0, 0.0)
	light.light_energy = 1.1
	_viewport.add_child(light)
	var camera: Camera3D = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 0.46
	camera.position = Vector3(0.0, 0.25, 1.0)
	camera.rotation.x = -atan(0.25)
	var environment: Environment = Environment.new()
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color.WHITE
	environment.ambient_light_energy = 0.5
	camera.environment = environment
	_viewport.add_child(camera)


func _draw() -> void:
	var picture: Texture2D = icon
	if picture == null and _viewport != null:
		picture = _viewport.get_texture()
	if picture != null:
		draw_texture_rect(picture, Rect2(Vector2.ZERO, Vector2.ONE * size.y), false)
