@tool
extends BFLogicNode
## Gives a boss new power: it heals and becomes faster.

## Name of the boss in the level.
@export var object: StringName
## Half hearts.
@export_range(0, 100) var heal: int = 6
@export_range(0.5, 3.0, 0.1) var speed: float = 1.3


func describe() -> String:
	return "%s: +%d" % [object, heal]


func _run(_input: int, data: Dictionary) -> void:
	var boss: BFBoss = find_object(object) as BFBoss
	if boss != null and boss.state == BFBoss.State.FIGHT:
		boss.character.heal(heal)
		boss.character.speed_factor = speed
		BFVfx.get_default().ring(boss.character.global_position, Color("f2b705"), 3.0, 0.6)
		BFAudio.get_default().play_at(&"build", boss.character.global_position, 0.6)
	go(0, data)
