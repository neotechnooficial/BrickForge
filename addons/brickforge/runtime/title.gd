extends Node3D
## Scene behind the title screen: slowly turning bricks, or a level flyover.

var _camera: Camera3D
var _backdrop: BFLevelBackdrop
var _clock: float = 0.0
var _colors: Array[Color] = [Color("c91a09"), Color("0055bf"), Color("f2cd37"), Color("237841"), Color("f57d20")]


func _ready() -> void:
	var screen_data: BFScreenData = BFMenus.find_screen(&"title")
	_backdrop = BFLevelBackdrop.create(screen_data.background_level) if screen_data != null and not screen_data.background_level.is_empty() else null
	if _backdrop != null:
		add_child(_backdrop)
		_backdrop.camera.make_current()
	else:
		_build_bricks()
	BFAudio.get_default().play_music(screen_data.music if screen_data != null and not screen_data.music.is_empty() else &"title")
	var menus: BFMenus = BFMenus.get_default()
	menus.close_all()
	menus.open(&"title")
	var screen: StringName = BF.api.flow.context.get(&"screen", &"")
	if not screen.is_empty():
		menus.open(screen)


func _build_bricks() -> void:
	add_child(BFLighting.make_environment("day"))
	add_child(BFLighting.make_sun("day"))
	_camera = Camera3D.new()
	add_child(_camera)
	_camera.make_current()
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = 4
	add_child(BFShape.brick(Vector3(24.0, 0.48, 24.0), Color("4b9f4a")))
	for index: int in 70:
		var angle: float = random.randf() * TAU
		var distance: float = random.randf_range(3.0, 11.0)
		var size: Vector3 = Vector3(random.randi_range(2, 6) * BF.STUD, BF.BRICK, 2.0 * BF.STUD)
		var place: Vector3 = Vector3(cos(angle), 0.0, sin(angle)) * distance
		place = place.snapped(Vector3(BF.STUD, 1.0, BF.STUD)) + Vector3.UP * 0.48
		for level: int in random.randi_range(1, 5):
			var brick: Node3D = BFShape.brick(size, _colors[random.randi() % _colors.size()])
			brick.position = place + Vector3.UP * BF.BRICK * level - Vector3.UP * BF.BRICK
			add_child(brick)


func _process(delta: float) -> void:
	if _camera == null:
		return
	_clock += delta * 0.08
	_camera.position = Vector3(cos(_clock) * 13.0, 5.5, sin(_clock) * 13.0)
	_camera.look_at(Vector3(0.0, 1.2, 0.0))
