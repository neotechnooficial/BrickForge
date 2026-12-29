@tool
class_name BFBoss
extends BFLevelObject
## Runs a boss battle in a level.

enum State { WAITING, INTRO, FIGHT, CHANGING, BEATEN, DEFEATED }

## Shown on the HUD.
static var current: BFBoss

@export var boss: StringName = &""
@export_enum("start", "near", "logic") var appears: String = "near"
@export_range(1.0, 60.0, 0.5) var near_distance: float = 10.0

const WEAK_POINT_SECONDS: float = 5.0

var def: BFBossDefinition
var brain: BFEnemyBrain
var character: BFCharacter
var behavior: BFBossBehavior
var state: State = State.WAITING
var phase_index: int = -1
var phase_time: float = 0.0
var helpers: Array[BFEnemyBrain] = []

var _wait: float = 0.0
var _weak_points: Array[BFWeakPoint] = []
var _weak_wait: float = -1.0
var _helper_wait: float = -1.0
var _line_wait: float = 6.0
var _next_line: int = 0
var _signals: Dictionary[String, bool] = {}
var _finisher_point: BFFinisherPoint


func _ready() -> void:
	def = BF.api.content.get_item(&"bosses", boss) as BFBossDefinition
	if level == null or Engine.is_editor_hint():
		_show_preview()
		return
	if def == null:
		BFLog.warn(&"bosses", "'%s': unknown boss '%s'." % [object_name, boss])
		return
	BF.api.events.subscribe(&"logic_signal", _on_signal)
	if appears == "start":
		start.call_deferred()


func _show_preview() -> void:
	var figure: BFCharacterDef = def.figure if def != null else BFCharacterDef.new()
	var script: GDScript = BF.api.registry.get_entry(&"body_types", figure.body_type)
	var visual: BFCharacterVisual = (script if script != null else BFMinifigVisual).new()
	visual.build(figure, figure.appearance)
	add_child(visual)


func get_phase() -> BFBossPhase:
	return def.phases[phase_index] if phase_index >= 0 and phase_index < def.phases.size() else null


## Brings the boss into the arena.
func start() -> void:
	if state != State.WAITING or def == null or not is_inside_tree():
		return
	var enemy: BFEnemyDef = BFEnemyDef.new()
	enemy.id = def.id
	enemy.display_name = def.display_name
	enemy.figure = def.figure.duplicate() as BFCharacterDef
	enemy.figure.display_name = def.display_name
	@warning_ignore("integer_division")
	enemy.figure.max_hearts = maxi((def.health + 1) / 2, 1)
	enemy.figure.health_points = get_max_health()
	enemy.sight = maxf(def.arena_radius * 2.5, 20.0)
	enemy.studs = def.studs
	enemy.heart_chance = 0.0
	enemy.knockback = 0.0
	enemy.can_be_carried = false
	var script: GDScript = BFBlockBossBehavior
	if not def.behavior.is_empty() and BF.api.registry.has_entry(&"boss_behaviors", def.behavior):
		script = BF.api.registry.get_entry(&"boss_behaviors", def.behavior)
	brain = BFEnemyBrain.create(enemy, script)
	behavior = brain.behavior as BFBossBehavior
	behavior.boss = self
	brain.arena_radius = def.arena_radius
	brain.is_active = false
	character = brain.character
	character.time_group = &"bosses"
	character.hit_gate = _accepts_hit
	brain.enter(level, global_position + Vector3.UP * 0.05, global_basis.z.normalized())
	character.hurtbox.filter = _reacts_to
	character.died.connect(_on_died)
	character.health = get_max_health()
	current = self
	state = State.INTRO
	_wait = 2.0
	character.play_action(&"celebrate", 1.8)
	if not def.intro_line.is_empty():
		say(def.intro_line)
	if not def.music.is_empty():
		BFAudio.get_default().play_music(def.music)
	BF.api.events.emit(&"boss_started", {&"boss": self, &"id": def.id})
	send(&"started")


func say(line: String) -> void:
	character.play_action(&"talk", 1.5)
	BFHud.show_message("%s: %s" % [tr(def.display_name), tr(line)], 3.0)


func _physics_process(unscaled_delta: float) -> void:
	if level == null or def == null or Engine.is_editor_hint():
		return
	if state == State.WAITING:
		if appears == "near" and is_enabled and level.get_nearest_character(global_position, near_distance) != null:
			start()
		return
	if state in [State.DEFEATED, State.BEATEN]:
		return
	var delta: float = BF.api.time.scaled_delta(&"bosses", unscaled_delta)
	if state in [State.INTRO, State.CHANGING]:
		_wait -= delta
		if _wait <= 0.0:
			if state == State.INTRO:
				_start_phase(0)
			state = State.FIGHT
			brain.is_active = true
			character.is_invincible = false
		return
	phase_time += delta
	_update_helpers(delta)
	_update_weak_points(delta)
	_update_lines(delta)
	if phase_index + 1 < def.phases.size():
		if _is_due(def.phases[phase_index + 1]):
			next_phase()
	elif not def.finisher.is_empty() and character.health <= character.min_health:
		_beat()


# --- Phases ------------------------------------------------------------------------------------

func _is_due(phase: BFBossPhase) -> bool:
	match phase.trigger:
		BFBossPhase.Trigger.TIME:
			return phase_time >= phase.after_seconds
		BFBossPhase.Trigger.OBJECTIVE:
			var running: BFLevel = level as BFLevel
			return running != null and running.objectives != null and running.objectives.entries.any(func(entry: BFObjectiveTracker.Entry) -> bool:
				return entry.is_done and String(entry.data.id) == phase.trigger_name)
		BFBossPhase.Trigger.EVENT:
			return _signals.has(phase.trigger_name)
	return character.health <= _get_health_at(phase)


## In the units of [member BFCharacter.health].
func get_max_health() -> int:
	return BFHealthModel.get_default().get_boss_health(def)


func _get_health_at(phase: BFBossPhase) -> int:
	return maxi(ceili(get_max_health() * phase.at_health), 1)


func next_phase() -> void:
	if state != State.FIGHT or phase_index + 1 >= def.phases.size():
		return
	behavior.stop_attacks()
	brain.is_active = false
	character.is_invincible = true
	character.intent.clear()
	character.stun_time = 0.0
	character.play_action(&"scared", 0.8)
	BFVfx.get_default().ring(character.global_position, Color("ff4060"), 5.0, 0.6)
	BF.api.camera.shake(0.5)
	BFAudio.get_default().play_at(&"explosion", character.global_position, 0.7)
	state = State.CHANGING
	_wait = 1.6
	_start_phase(phase_index + 1)


func _start_phase(index: int) -> void:
	phase_index = index
	phase_time = 0.0
	_signals.clear()
	var phase: BFBossPhase = get_phase()
	if phase == null:
		return
	character.speed_factor = phase.speed_factor
	# A phase cannot be skipped with one strong blow.
	character.min_health = 0
	if index + 1 < def.phases.size():
		var next: BFBossPhase = def.phases[index + 1]
		character.min_health = _get_health_at(next) if next.trigger == BFBossPhase.Trigger.HEALTH else 1
		if next.trigger == BFBossPhase.Trigger.EVENT and next.trigger_name.contains(":"):
			_listen(next.trigger_name)
	elif not def.finisher.is_empty():
		character.min_health = 1
	for change: BFArenaChange in phase.changes:
		if change != null:
			change.run(self)
	_clear_weak_points()
	_weak_wait = 0.0 if phase.vulnerable == BFBossPhase.Vulnerable.WEAK_POINTS else -1.0
	_helper_wait = 0.5 if not phase.helper.is_empty() and phase.helper_count > 0 else -1.0
	_next_line = 0
	_line_wait = 0.1
	behavior.phase_started(index, phase)
	BF.api.events.emit(&"boss_phase_changed", {&"boss": self, &"phase": index + 1})
	send(&"phase_changed", {&"phase": index + 1})
	send(StringName("phase_%d" % (index + 1)))


func _listen(name_and_event: String) -> void:
	var parts: PackedStringArray = name_and_event.split(":")
	var target: BFLevelObject = level.find_object(StringName(parts[0]))
	if target != null:
		target.triggered.connect(func(event: StringName, _data: Dictionary) -> void:
			if String(event) == parts[1]:
				_signals[name_and_event] = true)


func _on_signal(event: BFEvent) -> void:
	_signals[str(event.data[&"name"])] = true


func _update_lines(delta: float) -> void:
	var lines: PackedStringArray = get_phase().lines
	if lines.is_empty():
		return
	_line_wait -= delta
	if _line_wait <= 0.0:
		_line_wait = 9.0
		if _next_line < lines.size():
			say(lines[_next_line])
			_next_line += 1


func _update_helpers(delta: float) -> void:
	if _helper_wait < 0.0:
		return
	_helper_wait -= delta
	if _helper_wait >= 0.0:
		return
	var phase: BFBossPhase = get_phase()
	_helper_wait = phase.helpers_every if phase.helpers_every > 0.0 else -1.0
	var source: BFEnemyDef = BF.api.content.get_item(&"enemies", phase.helper) as BFEnemyDef
	helpers = helpers.filter(func(entry: Variant) -> bool: return is_instance_valid(entry))
	if source == null:
		return
	while helpers.size() < phase.helper_count:
		var made: BFEnemyBrain = BFEnemyBrain.create(source)
		var point: Vector3 = BFDangerMark.find_ground(character, BFEnemyAttack.pick_point(brain))
		made.enter(level, point + Vector3.UP * 0.1)
		BFVfx.get_default().sparkle(point + Vector3.UP, Color("b060ff"), 14)
		helpers.append(made)


# --- Weakness ----------------------------------------------------------------------------------

## Whether an attack with these tags can hurt the boss now.
func _reacts_to(tags: Array[StringName]) -> bool:
	if state != State.FIGHT:
		return false
	match get_phase().vulnerable:
		BFBossPhase.Vulnerable.AFTER_ATTACK:
			return behavior.is_open()
		BFBossPhase.Vulnerable.WEAK_POINTS:
			return false
		BFBossPhase.Vulnerable.ONLY_TAGS:
			return get_phase().needed_tags.any(func(tag: StringName) -> bool: return tag in tags)
	return true


func _accepts_hit(hit: BFHit) -> bool:
	return _reacts_to(hit.tags) and behavior.accepts_hit(hit)


func _update_weak_points(delta: float) -> void:
	if _weak_wait < 0.0:
		return
	_weak_wait -= delta
	if _weak_wait >= 0.0:
		return
	var phase: BFBossPhase = get_phase()
	for place: Vector3 in phase.weak_points:
		var point: BFWeakPoint = BFWeakPoint.new()
		point.hits_left = phase.weak_point_hits
		character.visual.add_child(point)
		point.position = place
		point.broken.connect(_on_weak_point_broken.bind(point))
		_weak_points.append(point)


func _on_weak_point_broken(point: BFWeakPoint) -> void:
	_weak_points.erase(point)
	hurt(get_phase().weak_point_damage)
	character.play_action(&"hurt", 0.4)
	if _weak_points.is_empty() and state == State.FIGHT:
		# All are gone: the boss is dazed, then they grow back.
		character.stun(2.0)
		_weak_wait = WEAK_POINT_SECONDS


func _clear_weak_points() -> void:
	for point: BFWeakPoint in _weak_points:
		if is_instance_valid(point):
			point.queue_free()
	_weak_points.clear()


## Damage that ignores the rules of the phase, but does not skip a phase.
func hurt(half_hearts: int) -> void:
	if state == State.FIGHT:
		character.lose_health(half_hearts)


# --- End ---------------------------------------------------------------------------------------

func _beat() -> void:
	state = State.BEATEN
	behavior.stop_attacks()
	brain.is_active = false
	character.intent.clear()
	character.is_invincible = true
	character.stun_time = 9999.0
	_clear_weak_points()
	_finisher_point = BFFinisherPoint.new()
	_finisher_point.boss = self
	_finisher_point.level = level
	level.add_effect(_finisher_point)
	_finisher_point.global_position = character.global_position
	BFHud.show_message(tr("Go close and press special to finish it!"), 5.0)
	send(&"beaten")


func start_finisher(hero: BFCharacter) -> void:
	var game: BFMiniGame = BFMiniGameHost.get_default().start(def.finisher, hero, {&"difficulty": def.finisher_difficulty}, _on_finisher_done)
	if game == null and state == State.BEATEN:
		_on_finisher_done(true)


func _on_finisher_done(success: bool) -> void:
	if state != State.BEATEN or not is_instance_valid(character):
		return
	if is_instance_valid(_finisher_point):
		_finisher_point.queue_free()
	character.is_invincible = false
	character.stun_time = 0.0
	if success:
		character.min_health = 0
		character.defeat()
		return
	character.heal_units(maxi(roundi(get_max_health() * 0.15), 1))
	state = State.FIGHT
	brain.is_active = true


func _on_died() -> void:
	state = State.DEFEATED
	_clear_weak_points()
	for helper: Variant in helpers + (brain.get_meta(BFSummonAttack.META, []) as Array):
		if is_instance_valid(helper):
			(helper as BFEnemyBrain).character.defeat()
	if not def.defeat_line.is_empty():
		BFHud.show_message("%s: %s" % [tr(def.display_name), tr(def.defeat_line)], 4.0)
	BF.api.camera.shake(0.8)
	BF.api.time.slow_motion(0.35, 0.9)
	BFVfx.get_default().explosion(character.global_position + Vector3.UP, 4.0)
	BFAudio.get_default().play(&"fanfare")
	var running: BFLevel = level as BFLevel
	if running != null and running.data != null:
		BFAudio.get_default().play_music(running.data.music)
	if current == self:
		current = null
	BF.api.events.emit(&"boss_defeated", {&"boss": self, &"id": def.id})
	send(&"defeated")


func _exit_tree() -> void:
	if current == self:
		current = null
	if level != null and BF.api != null and not Engine.is_editor_hint():
		BF.api.events.unsubscribe(&"logic_signal", _on_signal)


# --- HUD, logic and checker --------------------------------------------------------------------

## Data for the HUD source "boss". Strong enemies with a bar use it too.
static func read_hud(_index: int) -> Variant:
	if is_instance_valid(current) and current.state != State.WAITING and is_instance_valid(current.character):
		var pips: PackedFloat32Array = PackedFloat32Array()
		for index: int in range(1, current.def.phases.size()):
			if current.def.phases[index].trigger == BFBossPhase.Trigger.HEALTH:
				pips.append(current.def.phases[index].at_health)
		return {
			"active": true, "name": current.def.display_name, "phase": current.phase_index + 1, "phases": current.def.phases.size(),
			"phase_name": current.get_phase().display_name if current.get_phase() != null else "", "health": current.character.health, "max_health": current.get_max_health(),
			"health_text": BFHealthModel.get_default().get_text(current.character.health, current.get_max_health()),
			"share": float(current.character.health) / current.get_max_health(), "pips": pips, "style": current.def.health_style,
		}
	for brain: BFEnemyBrain in BFEnemySystem.get_default().brains:
		if brain.def.shows_bar and brain.target != null and brain.character.is_alive():
			var full: int = brain.character.get_max_health()
			return {
				"active": true, "name": brain.def.display_name, "phase": 1, "phases": 1, "phase_name": "", "health": brain.character.health, "max_health": full,
				"health_text": BFHealthModel.get_default().get_text(brain.character.health, full),
				"share": float(brain.character.health) / full, "pips": PackedFloat32Array(), "style": "bar",
			}
	return {"active": false, "name": "", "phase": 0, "phases": 0, "phase_name": "", "health": 0, "max_health": 1, "health_text": "", "share": 0.0, "pips": PackedFloat32Array(), "style": "bar"}


func get_logic_events() -> Array[StringName]:
	var events: Array[StringName] = [&"started", &"phase_changed", &"beaten", &"defeated"]
	var source: BFBossDefinition = BF.api.content.get_item(&"bosses", boss) as BFBossDefinition
	if source != null:
		for index: int in source.phases.size():
			events.append(StringName("phase_%d" % (index + 1)))
	return events


func get_logic_actions() -> Array[StringName]:
	var actions: Array[StringName] = super()
	actions.append_array([&"start", &"stun", &"damage", &"next_phase", &"defeat"])
	return actions


func run_action(action: StringName, argument: Variant = null) -> void:
	match action:
		&"start":
			start()
		&"stun":
			if state == State.FIGHT:
				character.stun(3.0)
		&"damage":
			hurt(int(str(argument)) if argument != null and str(argument).is_valid_int() else 4)
		&"next_phase":
			next_phase()
		&"defeat":
			if is_instance_valid(character):
				character.min_health = 0
				character.is_invincible = false
				character.defeat()
		_:
			super(action, argument)


func describe_for_solver(info: BFSolveInfo) -> void:
	info.events = get_logic_events()
	info.reach = 6.0
	var source: BFBossDefinition = BF.api.content.get_item(&"bosses", boss) as BFBossDefinition
	if source != null:
		info.studs = source.studs
