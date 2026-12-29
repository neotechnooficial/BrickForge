@tool
class_name BFCustomVisual
extends BFCharacterVisual
## Shows any scene, such as an imported glTF figure. Plays animations with matching names when they exist:
## idle, run, jump, attack_1, hurt and so on.

var _player: AnimationPlayer
var _scene: Node3D


func build(def: BFCharacterDef, look: BFFigureAppearance) -> void:
	if def.custom_scene == null:
		add_child(BFShape.brick(Vector3(0.8, def.height, 0.8), look.torso))
		return
	_scene = def.custom_scene.instantiate() as Node3D
	if _scene == null:
		return
	add_child(_scene)
	_scene.scale = Vector3.ONE * look.scale
	var players: Array[Node] = _scene.find_children("*", "AnimationPlayer", true, false)
	_player = players[0] as AnimationPlayer if not players.is_empty() else null


func get_socket(socket: StringName) -> Node3D:
	var node: Node3D = _scene.find_child(String(socket), true, false) as Node3D if _scene != null else null
	return node if node != null else self


func update_pose(character: BFCharacter, delta: float) -> void:
	advance(delta)
	if _player == null:
		return
	var wanted: String = "idle"
	if not action.is_empty() and _player.has_animation(action):
		wanted = action
	elif not character.is_grounded():
		wanted = "jump"
	elif Vector2(character.velocity.x, character.velocity.z).length() > 0.4:
		wanted = "run"
	if _player.has_animation(wanted) and _player.current_animation != wanted:
		_player.play(wanted, 0.15)
