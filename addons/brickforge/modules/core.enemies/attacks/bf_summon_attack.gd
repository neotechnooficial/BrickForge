@tool
class_name BFSummonAttack
extends BFEnemyAttack
## Calls helpers.

@export var enemy: StringName = &""
@export_range(1, 12) var count: int = 3
## No more than this many helpers at the same time.
@export_range(1, 30) var limit: int = 6

const META: StringName = &"bf_helpers"


func get_title() -> String:
	return "Summon Helpers"


func _begin(brain: BFEnemyBrain) -> void:
	brain.character.play_action(&"cast", 0.6)
	var helper: BFEnemyDef = BF.api.content.get_item(&"enemies", enemy) as BFEnemyDef
	if helper == null:
		return
	var living: Array = brain.get_meta(META, [])
	living = living.filter(func(entry: Variant) -> bool: return is_instance_valid(entry))
	for index: int in count:
		if living.size() >= limit:
			break
		var angle: float = TAU * index / count + randf() * 0.5
		var point: Vector3 = brain.character.global_position + Vector3(sin(angle), 0.1, cos(angle)) * (brain.character.def.radius + 2.2)
		var made: BFEnemyBrain = BFEnemyBrain.create(helper)
		made.enter(brain.level, point, Vector3(sin(angle), 0.0, cos(angle)))
		BFVfx.get_default().sparkle(point + Vector3.UP, Color("b060ff"), 14)
		living.append(made)
	brain.set_meta(META, living)
