@tool
class_name BFNpc
extends BFInteractable
## Somebody who talks, gives a quest, or walks along with the players.

@export var character: StringName = &""
@export var lines: Array[BFDialogueLine] = []
@export var quest: StringName = &""
## Walks around this far from its place.
@export_range(0.0, 20.0, 0.5) var wander: float = 0.0
@export var animation: StringName = &""

var actor: BFCharacter
var _marker: Label3D
var _goal: Vector3
var _wait: float = 1.0
var _leader: BFCharacter
var _is_busy: bool = false


func _ready() -> void:
	radius = maxf(radius, 1.7)
	var def: BFCharacterDef = BF.api.content.get_item(&"characters", character) as BFCharacterDef
	if def == null:
		def = BFCharacterDef.new()
	if level == null or Engine.is_editor_hint():
		var script: GDScript = BF.api.registry.get_entry(&"body_types", def.body_type)
		var visual: BFCharacterVisual = (script if script != null else BFMinifigVisual).new()
		visual.build(def, def.appearance)
		add_child(visual)
		return
	actor = BFCharacter.create(def)
	actor.team = &"neutral"
	actor.facing = global_basis.z.normalized()
	actor.top_level = true
	actor.is_invincible = true
	add_child(actor)
	actor.global_position = global_position
	actor.safe_position = global_position
	_goal = global_position
	_marker = BFShape.label("", def.height + 0.75)
	_marker.modulate = Color("ffd23c")
	_marker.font_size = 96
	actor.add_child(_marker)


func get_use_point(_character: BFCharacter) -> Vector3:
	return actor.global_position if is_instance_valid(actor) else global_position


func can_use(user: BFCharacter) -> bool:
	return user.get_player() != null and not _is_busy and super(user)


func _on_begin(user: BFCharacter) -> void:
	user.stop_using()
	actor.face_towards(user.global_position)
	_wait = 4.0
	send(&"talked", {&"character": user})
	activate(user)
	talk()


## Says what fits: the offer, a reminder, thanks, or small talk.
func talk() -> void:
	var quests: BFQuests = BFQuests.get_default()
	var data: BFQuest = BFQuests.find(quest)
	var said: Array[BFDialogueLine] = lines
	var done: Callable = func() -> void: pass
	if data != null:
		match quests.get_state(quest):
			"":
				if quests.is_available(quest):
					said = data.start_lines
					done = func() -> void: quests.start(quest)
			"active":
				said = data.waiting_lines
			"ready":
				said = data.thanks_lines
				done = func() -> void: quests.finish(quest)
	_is_busy = true
	BFDialoguePlayer.get_default().say(said, actor, func() -> void:
		if is_instance_valid(self):
			_is_busy = false
		done.call())


## Walks behind this character until it arrives somewhere.
func follow(leader: BFCharacter) -> void:
	_leader = leader


func is_following() -> bool:
	return is_instance_valid(_leader)


func _physics_process(delta: float) -> void:
	if not is_instance_valid(actor):
		return
	_marker.text = _get_marker()
	actor.intent.clear()
	if _is_busy:
		return
	if is_instance_valid(_leader):
		if not _leader.is_alive() or _leader.get_player() == null:
			_leader = _find_leader()
		if _leader != null and actor.global_position.distance_to(_leader.global_position) > 18.0:
			actor.global_position = _leader.global_position - _leader.facing * 1.5 + Vector3.UP * 0.2
		if _leader != null:
			_walk(_leader.global_position, 2.2, 1.0)
		return
	if wander > 0.0:
		_wait -= delta
		if _wait <= 0.0:
			_wait = randf_range(3.0, 7.0)
			var angle: float = randf() * TAU
			_goal = global_position + Vector3(cos(angle), 0.0, sin(angle)) * randf() * wander
		_walk(_goal, 0.4, 0.4)
	elif not animation.is_empty():
		_wait -= delta
		if _wait <= 0.0:
			_wait = 2.5
			actor.play_action(animation, 1.6)


func _find_leader() -> BFCharacter:
	for member: BFCharacter in level.get_party():
		if member.get_player() != null and member.is_alive():
			return member
	return null


func _walk(point: Vector3, near: float, strength: float) -> void:
	var way: Vector3 = (point - actor.global_position) * Vector3(1.0, 0.0, 1.0)
	if way.length() > near:
		actor.intent.move = way.normalized() * strength
		# Small steps are jumped over.
		actor.intent.set_held(&"jump", actor.is_on_wall())


func _get_marker() -> String:
	if quest.is_empty() or _is_busy:
		return ""
	var quests: BFQuests = BFQuests.get_default()
	if quests.get_state(quest) == "ready":
		return "?"
	return "!" if quests.is_available(quest) else ""


func get_map_color() -> Color:
	return Color("ffd23c") if is_instance_valid(_marker) and not _marker.text.is_empty() else Color.TRANSPARENT


func get_logic_events() -> Array[StringName]:
	return [&"talked", &"arrived", &"activated"]


func get_logic_actions() -> Array[StringName]:
	var actions: Array[StringName] = super()
	actions.append_array([&"follow", &"stay", &"talk", &"reset"])
	return actions


func run_action(action: StringName, argument: Variant = null) -> void:
	match action:
		&"follow":
			follow(_find_leader())
		&"stay":
			_leader = null
			_goal = actor.global_position
		&"talk":
			talk()
		&"reset":
			_leader = null
			actor.global_position = global_position
		_:
			super(action, argument)


func set_present(present: bool) -> void:
	super(present)
	if is_instance_valid(actor):
		actor.visible = present


func describe_for_solver(info: BFSolveInfo) -> void:
	info.required = required
	info.reach = radius
	info.events = [&"talked", &"arrived", &"activated"]
