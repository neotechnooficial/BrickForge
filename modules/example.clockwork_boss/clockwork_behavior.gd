@tool
class_name ExampleClockworkBehavior
extends BFBlockBossBehavior
## Phase 1: gears around the arena protect the boss. Phase 2: only a cannon hurts it, and the players must build that first.
## The attacks come from the phases of the definition, so they can be changed in the Boss Editor.

static var settings: ExampleClockworkSettings

var gears: Array[ExampleBossGear] = []


func phase_started(index: int, phase: BFBossPhase) -> void:
	super(index, phase)
	if index == 0:
		_place_gears()
	elif index == 1:
		_remove_gears()
		_place_cannon()


## While gears turn, every blow bounces off.
func accepts_hit(_hit: BFHit) -> bool:
	return get_turning() == 0


func get_turning() -> int:
	return gears.filter(func(gear: Variant) -> bool: return is_instance_valid(gear) and not (gear as ExampleBossGear).is_stopped).size()


func _spawn(type: StringName, name: String, point: Vector3, values: Dictionary = {}) -> BFLevelObject:
	var ground: Vector3 = BFDangerMark.find_ground(character, point)
	return boss.level.spawn_object(BFObjectData.make(type, "%s_%s" % [boss.object_name, name], ground, values))


func _place_gears() -> void:
	for index: int in settings.gears:
		var direction: Vector3 = Vector3.BACK.rotated(Vector3.UP, TAU * (index + 0.5) / settings.gears)
		var gear: ExampleBossGear = _spawn(&"example.clockwork_boss.gear", "gear_%d" % (index + 1), brain.home + direction * brain.arena_radius * 0.7) as ExampleBossGear
		if gear != null:
			gear.stopped.connect(_on_gear_stopped)
			gears.append(gear)
	_hint("Its gears protect it! Freeze them!")


## Shown after the words of the boss.
func _hint(text: String) -> void:
	var phase: int = boss.phase_index
	boss.get_tree().create_timer(3.4, false).timeout.connect(func() -> void:
		if is_instance_valid(boss) and boss.state == BFBoss.State.FIGHT and boss.phase_index == phase:
			BFHud.show_message(boss.tr(text), 4.0))


func _remove_gears() -> void:
	for gear: Variant in gears:
		if is_instance_valid(gear):
			BFVfx.get_default().brick_burst((gear as ExampleBossGear).global_position + Vector3.UP, [(gear as ExampleBossGear).color], 8)
			(gear as ExampleBossGear).queue_free()
	gears.clear()


func _on_gear_stopped(_gear: ExampleBossGear) -> void:
	boss.hurt(settings.gear_damage)
	var left: int = get_turning()
	BF.api.events.emit(&"example.clockwork_boss.gear_stopped", {&"boss": boss, &"left": left})
	if left == 0:
		character.stun(1.5)
		# The second phase of the definition waits for this signal.
		BF.api.events.emit(&"logic_signal", {&"name": "clockwork_gears_stopped", &"character": character})


func _place_cannon() -> void:
	var place: Vector3 = brain.home + Vector3.BACK * brain.arena_radius * 0.75
	var cannon: BFLevelObject = _spawn(&"core.cannon", "cannon", place, {&"damage": settings.cannon_damage, &"reload_seconds": 4.0, &"target": boss.object_name})
	if cannon == null:
		return
	_spawn(&"core.build_pile", "cannon_parts", place, {&"build_seconds": 2.5, &"color": Color("3a3f4a"), &"studs": 0, &"reveals": [cannon.object_name] as Array[StringName]})
	_hint("Build the cannon!")
