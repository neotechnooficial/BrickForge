@tool
class_name BFBossDefinition
extends Resource
## A boss battle: the figure, its health and its phases. Made on the Enemies page.

@export var id: StringName
@export var display_name: String = "New Boss"
@export var group: String = "Bosses"
@export var figure: BFCharacterDef = BFCharacterDef.new()
## In half hearts, for all phases together.
@export_range(2, 400) var health: int = 40
## Exact health when the game counts health in numbers. 0 converts the value above.
@export_range(0, 1000000) var health_points: int = 0
@export_enum("bar", "hearts") var health_style: String = "bar"
@export var phases: Array[BFBossPhase] = []
## Registered script that controls the boss. Empty uses the attack blocks of the phases.
@export var behavior: StringName = &""

@export_group("Arena")
@export_range(3.0, 60.0, 0.5) var arena_radius: float = 11.0
@export var music: StringName = &"boss"

@export_group("Story")
@export var intro_line: String = ""
@export var defeat_line: String = ""

@export_group("Finish")
## Mini-game for the last blow, such as core.quick_time. Empty ends the battle with the last heart.
@export var finisher: StringName = &""
@export_range(1, 5) var finisher_difficulty: int = 2
@export var studs: int = 10000


func get_problems() -> PackedStringArray:
	var result: PackedStringArray = PackedStringArray()
	if phases.is_empty():
		result.append("Add at least one phase.")
	if not behavior.is_empty() and not BF.api.registry.has_entry(&"boss_behaviors", behavior):
		result.append("Unknown behavior '%s'." % behavior)
	if not finisher.is_empty() and not BF.api.registry.has_entry(&"minigames", finisher):
		result.append("Unknown mini-game '%s'." % finisher)
	var last: float = 1.0
	for index: int in phases.size():
		var phase: BFBossPhase = phases[index]
		if phase == null:
			continue
		if behavior.is_empty() and phase.attacks.is_empty():
			result.append("Phase %d has no attacks." % (index + 1))
		if index > 0 and phase.trigger == BFBossPhase.Trigger.HEALTH:
			if phase.at_health >= last:
				result.append("Phase %d must start with less health than the phase before." % (index + 1))
			last = phase.at_health
		if phase.vulnerable == BFBossPhase.Vulnerable.WEAK_POINTS and phase.weak_points.is_empty():
			result.append("Phase %d has no weak points." % (index + 1))
	return result
