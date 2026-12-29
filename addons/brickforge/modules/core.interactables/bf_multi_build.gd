@tool
class_name BFMultiBuild
extends BFInteractable
## One pile, several possible results. Hold special and push the stick left, right or forward to choose.
## Smashing the result gives the pile back.

## Objects of this level. One of them appears when it is built: left, right, forward.
@export var results: Array[StringName] = []
@export_range(0.5, 20.0, 0.1) var build_seconds: float = 1.5
@export var color: Color = Color("f57d20")

var choice: int = -1
var progress: float = 0.0
var _bricks: Array[Node3D] = []
var _tick: float = 0.0
var _clock: float = 0.0


func _ready() -> void:
	use_animation = &"build"
	for index: int in 12:
		var brick: Node3D = BFShape.brick(Vector3(0.38, 0.18, 0.38), color.lightened(0.1 * (index % 4)))
		add_child(brick)
		_bricks.append(brick)
	_hide_results.call_deferred()


func _hide_results() -> void:
	for result: StringName in results:
		var target: BFLevelObject = level.find_object(result) if level != null else null
		if target != null:
			target.set_present(false)


func _process(delta: float) -> void:
	_clock += delta
	for index: int in _bricks.size():
		var angle: float = index * 2.4
		_bricks[index].visible = choice == -1 or progress < float(index) / _bricks.size()
		_bricks[index].position = Vector3(cos(angle), 0.0, sin(angle)) * (0.2 + 0.05 * index) + Vector3.UP * absf(sin(_clock * 3.0 + index)) * 0.08


func can_use(character: BFCharacter) -> bool:
	return super(character) and choice == -1 or (is_enabled and character in users)


func _on_begin(character: BFCharacter) -> void:
	progress = 0.0
	choice = clampi(_read_choice(character), 0, results.size() - 1)


func _read_choice(character: BFCharacter) -> int:
	var stick: Vector2 = character.intent.stick
	if absf(stick.x) > 0.4:
		return 0 if stick.x < 0.0 else 1
	return 2 if stick.y > 0.4 and results.size() > 2 else 0


func _on_hold(character: BFCharacter, delta: float) -> void:
	progress += delta * BFBuildPile.build_speed_factor / build_seconds
	_tick += delta
	if _tick > 0.12:
		_tick = 0.0
		BFAudio.get_default().play_at(&"build", global_position, 0.8 + progress)
	if progress >= 1.0:
		build(choice, character)


func _on_end(_character: BFCharacter) -> void:
	if progress < 1.0:
		choice = -1


func build(index: int, character: BFCharacter = null) -> void:
	choice = index
	progress = 1.0
	is_enabled = false
	visible = false
	release_users()
	var target: BFLevelObject = level.find_object(results[index]) if level != null else null
	if target != null:
		target.set_present(true)
	BFAudio.get_default().play_at(&"build_done", global_position)
	BFVfx.get_default().sparkle(global_position + Vector3.UP, Color("ffe08a"), 24)
	send(&"built_%d" % (index + 1), {&"character": character})
	activate(character)


## Takes the result apart, so something else can be built.
func rebuild() -> void:
	if choice == -1:
		return
	_hide_results()
	choice = -1
	progress = 0.0
	is_enabled = true
	visible = true
	BFVfx.get_default().brick_burst(global_position + Vector3.UP, [color], 10)


func get_logic_events() -> Array[StringName]:
	return [&"activated", &"built_1", &"built_2", &"built_3"]


func get_logic_actions() -> Array[StringName]:
	var actions: Array[StringName] = super()
	actions.append(&"rebuild")
	return actions


func run_action(action: StringName, argument: Variant = null) -> void:
	if action == &"rebuild":
		rebuild()
	else:
		super(action, argument)


func describe_for_solver(info: BFSolveInfo) -> void:
	info.reveals = results
	info.events = [&"activated", &"built_1", &"built_2", &"built_3"]
