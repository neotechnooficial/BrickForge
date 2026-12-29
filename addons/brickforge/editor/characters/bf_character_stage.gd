@tool
class_name BFCharacterStage
extends VBoxContainer
## Turntable of the Character Editor. Plays animations and shows what abilities look like.

const POSES: Array[Array] = [
	["Stand", ""], ["Run", "run"], ["Jump", "jump"], ["Fly", "fly"], ["Swim", "swim"], ["Climb", "climb"], ["Sit", "sit"],
]

var view: BFEditor3DView = BFEditor3DView.new()
var is_turning: bool = false

var _character: BFCharacter
var _pose: String = ""
var _action: StringName = &""
var _action_wait: float = 0.0
var _controls: HFlowContainer = HFlowContainer.new()
var _abilities: HFlowContainer = HFlowContainer.new()
var _effects: Node3D = Node3D.new()


var _shown_height: float = 0.0


func _ready() -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	view.yaw = 0.45
	view.pitch = 0.18
	view.distance = 4.6
	view.pivot = Vector3(0.0, 1.0, 0.0)
	add_child(view)
	view.root.add_child(_effects)
	view.update_camera()
	add_child(_controls)
	add_child(_abilities)
	var names: PackedStringArray = PackedStringArray()
	for pose: Array in POSES:
		names.append(str(pose[0]))
	_controls.add_child(BFEditorUI.label("Pose"))
	_controls.add_child(BFEditorUI.option(names, 0, func(index: int) -> void: set_pose(str(POSES[index][1]))))
	var actions: PackedStringArray = PackedStringArray(["No action"])
	for action: StringName in BFFigurePose.ACTIONS:
		actions.append(String(action).capitalize())
	_controls.add_child(BFEditorUI.label("Action"))
	_controls.add_child(BFEditorUI.option(actions, 0, func(index: int) -> void: set_action(&"" if index == 0 else BFFigurePose.ACTIONS[index - 1])))
	var turn: CheckBox = CheckBox.new()
	turn.text = "Turn"
	turn.toggled.connect(func(on: bool) -> void: is_turning = on)
	_controls.add_child(turn)
	_controls.add_child(BFEditorUI.option(["Day", "Sunset", "Night", "Interior"], 0, func(index: int) -> void:
		view.set_lighting(["day", "sunset", "night", "interior"][index])))


func set_pose(pose: String) -> void:
	_pose = pose
	_apply_pose()


func set_action(action: StringName) -> void:
	_action = action
	_action_wait = 0.0


## Builds the figure again.
func show_character(def: BFCharacterDef, variant: BFCharacterVariant = null) -> void:
	var facing: float = _character.visual.rotation.y if _character != null else 0.0
	_clear()
	_character = BFCharacter.create(def, variant)
	_character.visual = BFCharacterVisual.create_for(_character)
	view.root.add_child(_character.visual)
	_character.visual.rotation.y = facing
	_apply_pose()
	# Keeps the zoom of the user until a figure of another size is shown.
	if not is_equal_approx(_shown_height, def.height):
		_shown_height = def.height
		view.distance = maxf(def.height * 2.45, 2.4)
	view.pivot.y = def.height * 0.52
	view.update_camera()
	BFEditorUI.clear(_abilities)
	var shown: Array[BFAbility] = def.abilities.duplicate()
	if variant != null and not variant.abilities.is_empty():
		shown = variant.abilities.duplicate()
	shown.append_array(def.wheel)
	for ability: BFAbility in shown:
		if ability != null:
			_abilities.add_child(BFEditorUI.button("▶ %s" % ability.display_name, preview_ability.bind(ability), "Show this ability"))


func _clear() -> void:
	if _character != null:
		_character.visual.queue_free()
		_character.free()
		_character = null


func _exit_tree() -> void:
	if is_queued_for_deletion():
		_clear()


func _apply_pose() -> void:
	if _character == null:
		return
	_character.is_posing = _pose not in ["jump", "fly", "swim"]
	_character.velocity = {"run": Vector3(0.0, 0.0, 5.5), "jump": Vector3(0.0, 3.0, 0.0), "fly": Vector3(0.0, 0.0, 6.0), "swim": Vector3(0.0, 0.0, 3.0), "climb": Vector3(0.0, 1.0, 0.0)}.get(_pose, Vector3.ZERO)
	_character.mode = {"fly": BFCharacter.Mode.FLY, "swim": BFCharacter.Mode.SWIM, "climb": BFCharacter.Mode.CLIMB, "sit": BFCharacter.Mode.SEATED}.get(_pose, BFCharacter.Mode.NORMAL)
	_character.visual.position.y = {"jump": 0.5, "fly": 0.8, "swim": 0.5, "climb": 0.5}.get(_pose, 0.0)


func _process(delta: float) -> void:
	if _character == null or not is_visible_in_tree():
		return
	var visual: BFCharacterVisual = _character.visual
	if is_turning:
		_character.facing = _character.facing.rotated(Vector3.UP, delta * 0.8)
	else:
		_character.facing = Vector3.BACK
	visual.set_facing(_character.facing)
	_action_wait -= delta
	if not _action.is_empty() and _action_wait <= 0.0:
		visual.play_action(_action, 0.9)
		_action_wait = 1.3
	visual.update_pose(_character, delta)


## Simple stand-in for the effect, because nothing is hit in the editor.
func preview_ability(ability: BFAbility) -> void:
	if _character == null:
		return
	ability.preview(_effects, _character.def.height * 0.55)
	_character.visual.play_action(ability.get_preview_animation(), 0.45)
	_action_wait = 1.0
