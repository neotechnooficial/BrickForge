@tool
class_name BFEnemyBrain
extends Node
## Controls one enemy: notices heroes and lets the behavior decide what to do.

signal defeated(brain: BFEnemyBrain)

const LOOK_SECONDS: float = 0.25

var def: BFEnemyDef
var character: BFCharacter
var behavior: BFEnemyBehavior
var level: BFLevelBase
var target: BFCharacter
var home: Vector3
var patrol: PackedVector3Array = PackedVector3Array()
## Radius of the place where the fight happens.
var arena_radius: float = 12.0
var is_active: bool = true

var _look_wait: float = randf() * LOOK_SECONDS


## Creates an enemy. Add the result to the level with [method enter].
static func create(enemy: BFEnemyDef, script: GDScript = null) -> BFEnemyBrain:
	var brain: BFEnemyBrain = BFEnemyBrain.new()
	brain.def = enemy
	brain.character = make_character(enemy.figure, enemy.id)
	brain.character.knockback_factor = enemy.knockback
	brain.character.can_be_carried = enemy.can_be_carried
	var source: GDScript = script
	if source == null:
		source = BF.api.registry.get_entry(&"enemy_behaviors", enemy.behavior)
	if source == null:
		BFLog.warn(&"enemies", "Unknown behavior '%s'." % enemy.behavior)
		source = BFMeleeBehavior
	brain.behavior = source.new()
	brain.behavior.brain = brain
	return brain


static func make_character(figure: BFCharacterDef, enemy_id: StringName) -> BFCharacter:
	var result: BFCharacter = BFCharacter.create(figure)
	result.name = String(enemy_id)
	result.team = &"enemy"
	result.time_group = &"enemies"
	return result


## Puts the enemy into a level.
func enter(in_level: BFLevelBase, point: Vector3, direction: Vector3 = Vector3.BACK) -> void:
	level = in_level
	character.facing = direction
	character.add_child(self)
	level.add_effect(character)
	character.global_position = point
	character.safe_position = point
	home = point
	character.died.connect(_on_died)
	behavior.setup()


func _init() -> void:
	process_physics_priority = -90


func _enter_tree() -> void:
	var system: BFEnemySystem = BFEnemySystem.get_default()
	if system != null:
		system.add(self)


func _exit_tree() -> void:
	var system: BFEnemySystem = BFEnemySystem.get_default()
	if system != null:
		system.remove(self)


func _physics_process(unscaled_delta: float) -> void:
	var delta: float = BF.api.time.scaled_delta(character.time_group, unscaled_delta)
	if delta <= 0.0 or not character.is_alive() or not is_active:
		return
	character.intent.clear()
	_look_wait -= delta
	if _look_wait <= 0.0:
		_look_wait = LOOK_SECONDS
		look()
	# Jumps and retreats of an attack lock the figure. Those are not interruptions.
	if character.can_act() or (character.mode == BFCharacter.Mode.LOCKED and character.stun_time <= 0.0):
		behavior.think(delta)
	else:
		behavior.interrupted()


## Chooses the closest hero that is near enough.
func look() -> void:
	var limit: float = def.sight * (1.8 if target != null else 1.0)
	var found: BFCharacter = null
	for hero: BFCharacter in level.get_party():
		if not hero.is_alive() or hero.has_tag(&"stealth") and hero.velocity.length() < 1.0:
			continue
		var gap: float = hero.global_position.distance_to(character.global_position)
		# Player characters are more interesting than partners.
		if hero.get_player() == null:
			gap *= 1.3
		if gap < limit:
			limit = gap
			found = hero
	if found != null and target == null:
		behavior.noticed()
	target = found


func _on_died() -> void:
	behavior.interrupted()
	var center: Vector3 = character.global_position + Vector3.UP
	if BFStudField.current != null and def.studs > 0:
		BFStudField.current.drop(center, def.studs)
		if randf() < def.heart_chance:
			BFStudField.current.drop_heart(center)
	BF.api.events.emit(&"enemy_defeated", {&"enemy": character, &"id": def.id, &"loot": def.loot, &"position": character.global_position})
	defeated.emit(self)
	character.queue_free()
