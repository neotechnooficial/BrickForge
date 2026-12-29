@tool
class_name BFCutscenePlayer
extends CanvasLayer
## Plays cutscenes in the running level. Service "cutscenes".

signal finished

## Seconds the skip button must be held.
const SKIP_SECONDS: float = 0.6
const FREEZE: Array[StringName] = [&"characters", &"enemies", &"bosses", &"platforms"]

var stage: BFCutsceneStage
var time: float = 0.0

var _skip: float = 0.0
var _scales: Dictionary[StringName, float] = {}
var _camera_before: Camera3D
var _hidden: Array[BFCharacter] = []
var _bars: Array[ColorRect] = []
var _cover: ColorRect = ColorRect.new()
var _hint: Label = Label.new()


static func get_default() -> BFCutscenePlayer:
	return BF.service(&"cutscenes") as BFCutscenePlayer


func _ready() -> void:
	# Above the game, below the HUD, so subtitles stay readable.
	layer = 5
	visible = false
	set_process(false)
	for index: int in 2:
		var bar: ColorRect = ColorRect.new()
		bar.color = Color.BLACK
		bar.set_anchors_preset(Control.PRESET_TOP_WIDE if index == 0 else Control.PRESET_BOTTOM_WIDE)
		_bars.append(bar)
		add_child(bar)
	_cover.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_cover)
	_hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 16)
	_hint.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_hint.grow_vertical = Control.GROW_DIRECTION_BEGIN
	add_child(_hint)


func is_playing() -> bool:
	return stage != null


## Returns false when there is nothing to play. Then [signal finished] is not sent.
func play(id: StringName, level: BFLevelBase) -> bool:
	if id.is_empty() or level == null:
		return false
	var cutscene: BFCutscene = BF.api.content.get_item(&"cutscenes", id) as BFCutscene
	if cutscene == null:
		BFLog.warn(&"cutscenes", "Unknown cutscene '%s'." % id)
		return false
	if level.skips_cutscenes() and not cutscene.plays_in_free_play:
		return false
	return play_cutscene(cutscene, level)


func play_cutscene(cutscene: BFCutscene, level: BFLevelBase) -> bool:
	if is_playing():
		stop(true)
	time = 0.0
	_skip = 0.0
	stage = BFCutsceneStage.new(cutscene, level)
	level.add_child(stage)
	stage.tree_exiting.connect(_on_stage_removed.bind(stage))
	_camera_before = level.get_viewport().get_camera_3d()
	stage.camera.make_current()
	for group: StringName in FREEZE:
		_scales[group] = BF.api.time.get_group_scale(group)
		BF.api.time.set_group_scale(group, 0.0)
	_hidden.clear()
	for character: BFCharacter in level.get_party():
		if character.visible:
			_hidden.append(character)
			character.visible = false
			character.stop_using()
	# Films show only words, no hearts and studs.
	BF.api.hud.context = &"mini_game"
	visible = true
	set_process(true)
	BF.api.events.emit(&"cutscene_started", {&"id": cutscene.id})
	_show_time()
	return true


func _process(delta: float) -> void:
	if stage == null or BF.api.time.is_paused():
		return
	var before: float = time
	time += delta
	stage.fire(before, time)
	if stage == null:
		return
	_show_time()
	_check_skip(delta)
	if stage != null and time >= stage.cutscene.get_length():
		stop(false)


func _show_time() -> void:
	stage.show_time(time)
	_cover.color = stage.cover
	BFHud.subtitle = stage.subtitle
	var window: Vector2 = get_viewport().get_visible_rect().size
	var height: float = window.y * 0.1 * minf(time / 0.4, 1.0) if stage.cutscene.has_letterbox else 0.0
	_bars[0].offset_bottom = height
	_bars[1].offset_top = -height


func _check_skip(delta: float) -> void:
	if not stage.cutscene.can_skip:
		return
	var is_held: bool = false
	for player: BFPlayer in BF.api.players.get_players():
		is_held = is_held or Input.is_action_pressed(BFInputBindings.action_name(player.index, &"jump"))
	_skip = _skip + delta if is_held else 0.0
	_hint.text = tr("Hold to skip") + " " + "●".repeat(ceili(_skip / SKIP_SECONDS * 4.0)) if is_held else ""
	if _skip >= SKIP_SECONDS:
		stop(true)


func stop(skipped: bool) -> void:
	if stage == null:
		return
	var old: BFCutsceneStage = stage
	stage = null
	if skipped:
		old.fire_missing_events(time)
	_restore()
	old.queue_free()
	BF.api.events.emit(&"cutscene_finished", {&"id": old.cutscene.id, &"skipped": skipped})
	finished.emit()


func _restore() -> void:
	set_process(false)
	visible = false
	_hint.text = ""
	BFHud.subtitle = {}
	BF.api.hud.context = &"normal"
	for group: StringName in _scales:
		BF.api.time.set_group_scale(group, _scales[group])
	_scales.clear()
	for character: BFCharacter in _hidden:
		if is_instance_valid(character):
			character.visible = true
	_hidden.clear()
	if is_instance_valid(_camera_before) and _camera_before.is_inside_tree():
		_camera_before.make_current()


## The level was closed in the middle of a cutscene.
func _on_stage_removed(removed: BFCutsceneStage) -> void:
	if stage == removed:
		stage = null
		_restore()
		for connection: Dictionary in finished.get_connections():
			finished.disconnect(connection["callable"] as Callable)
