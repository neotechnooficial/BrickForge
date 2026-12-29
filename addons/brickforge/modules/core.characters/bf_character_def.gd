@tool
class_name BFCharacterDef
extends Resource
## Everything that makes up a character.

@export var id: StringName
@export var display_name: String = "New Character"
## Group on the character screen of Free Play, such as "Heroes".
@export var group: String = "Heroes"
## Your own picture for the HUD, the character screen, the shop and all other menus. Best is a square.
## Empty shows the face of the figure.
@export var icon: Texture2D
## The ring around the icon: as in the HUD theme, in the color below, or none.
@export_enum("theme", "color", "none") var icon_border: String = "theme"
@export var icon_border_color: Color = Color("8f93d8")
## A registered body type: core.minifig, core.big_fig, core.creature or core.custom.
@export var body_type: StringName = &"core.minifig"
@export var appearance: BFFigureAppearance = BFFigureAppearance.new()
## Scene used by the body type core.custom.
@export var custom_scene: PackedScene

@export_group("Abilities")
@export var tags: Array[StringName] = []
@export var abilities: Array[BFAbility] = []
@export var variants: Array[BFCharacterVariant] = []
## Tools or spells. The player chooses one with a wheel. All their tags count for obstacles.
@export var wheel: Array[BFAbility] = []
@export_enum("Tools", "Spells", "Outfits") var wheel_name: String = "Tools"
## Fear zones of these kinds stop this character.
@export var fears: Array[StringName] = []

@export_group("Movement")
@export_range(1.0, 12.0, 0.1) var run_speed: float = 5.5
@export_range(0.2, 6.0, 0.1) var jump_height: float = 1.6
@export_range(0.5, 6.0, 0.1) var height: float = 1.9
@export_range(0.2, 2.0, 0.05) var radius: float = 0.35
## Extra ways of moving, such as running on walls. The first one that can start takes over from the classic movement.
@export var move_modes: Array[BFMoveMode] = []

## How it behaves while no player controls it: "core.helper", "core.peaceful", "core.fierce" or one of a module.
## Empty uses the game settings.
@export var partner_behavior: StringName = &""

@export_group("Combat")
@export_range(1, 20) var max_hearts: int = 4
## Exact health when the game counts health in numbers. 0 converts the value above.
@export_range(0, 1000000) var health_points: int = 0
## In half hearts.
@export_range(0, 20) var melee_damage: int = 1
## Exact damage when the game counts health in numbers. 0 converts the damage above.
@export_range(0, 1000000) var melee_points: int = 0
## Way of fighting, such as "core.sword", "core.fists", "core.spear", "core.hammer", "core.spin" or "core.kicks".
@export var melee_style: StringName = &"core.sword"
@export_range(0.5, 5.0, 0.1) var melee_reach: float = 1.2
## Damage types of melee attacks. The default smashes ordinary objects.
@export var melee_tags: Array[StringName] = [&"melee"]
@export var can_block: bool = false
## Returns shots while blocking.
@export var can_deflect: bool = false
@export var immunities: Array[StringName] = []
@export var weaknesses: Array[StringName] = []

@export_group("Animation")
## Way of moving, such as "core.classic", "core.heavy" or "core.robot".
@export var animation_style: StringName = &"core.classic"
## Small jokes when nothing happens: "scratch", "tap", "wave", "flip", "scared", "celebrate", "talk", "yawn" or "dance".
@export var fidgets: Array[StringName] = [&"scratch", &"tap", &"wave"]
@export var victory: StringName = &"celebrate"

@export_group("Sound")
@export var voice_sound: StringName = &"voice"
@export_range(0.5, 2.0, 0.05) var voice_pitch: float = 1.0
@export var footstep_sound: StringName = &"step"

@export_group("Unlocking")
## Off for people who only live in a world. Nobody can play or buy them.
@export var is_playable: bool = true
@export var unlock: BFUnlockRule = BFUnlockRule.new()


## All tags including those granted by abilities.
func get_all_tags() -> Array[StringName]:
	var result: Array[StringName] = tags.duplicate()
	for ability: BFAbility in abilities + wheel:
		if ability != null:
			for tag: StringName in ability.grants_tags:
				if tag not in result:
					result.append(tag)
	for mode: BFMoveMode in move_modes:
		if mode != null:
			for tag: StringName in mode.grants_tags:
				if tag not in result:
					result.append(tag)
	return result
