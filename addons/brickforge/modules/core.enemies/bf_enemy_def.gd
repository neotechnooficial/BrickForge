@tool
class_name BFEnemyDef
extends Resource
## Everything that makes up an enemy. Made on the Enemies page.

@export var id: StringName
@export var display_name: String = "New Enemy"
@export var group: String = "Enemies"
## Look, speed, hearts and abilities.
@export var figure: BFCharacterDef = BFCharacterDef.new()
## Registered behavior: core.melee, core.ranged, core.shielded, core.flying, core.swarm, core.turret, core.spawner or core.mini_boss.
@export var behavior: StringName = &"core.melee"

@export_group("Fighting")
## Notices heroes within this distance.
@export_range(1.0, 60.0, 0.5) var sight: float = 10.0
## Seconds between attacks.
@export_range(0.1, 10.0, 0.1) var attack_pause: float = 1.6
## Seconds of warning before a blow, so players can dodge.
@export_range(0.0, 3.0, 0.05) var windup: float = 0.45
## Shooting distance for ranged enemies.
@export_range(2.0, 40.0, 0.5) var shoot_distance: float = 8.0
@export var shot_color: Color = Color("ff5030")
@export_range(2.0, 40.0, 0.5) var shot_speed: float = 11.0
## Attacks for mini bosses. Used one after the other.
@export var attacks: Array[BFEnemyAttack] = []
## 0 cannot be pushed, 1 is normal.
@export_range(0.0, 2.0, 0.1) var knockback: float = 1.0
@export var can_be_carried: bool = true
## Shows a health bar on the screen.
@export var shows_bar: bool = false

@export_group("Helpers")
## Enemy that a spawner calls.
@export var minion: StringName = &""
@export_range(1, 12) var max_minions: int = 3
@export_range(1.0, 60.0, 0.5) var minion_seconds: float = 6.0

@export_group("Reward")
@export var studs: int = 120
@export_range(0.0, 1.0, 0.05) var heart_chance: float = 0.15
## Material -> amount, for crafting and quests.
@export var loot: Dictionary[StringName, int] = {}


func get_problems() -> PackedStringArray:
	var result: PackedStringArray = PackedStringArray()
	if not BF.api.registry.has_entry(&"enemy_behaviors", behavior):
		result.append("Unknown behavior '%s'." % behavior)
	if behavior == &"core.spawner" and not BF.api.content.has_item(&"enemies", minion):
		result.append("Choose the enemy that the spawner calls.")
	if behavior == &"core.mini_boss" and attacks.is_empty():
		result.append("Add at least one attack.")
	return result
