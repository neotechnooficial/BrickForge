@tool
class_name BFMeleeStyle
extends RefCounted
## How a character fights up close. Register your own in the "melee_styles" category.

var display_name: String = "Sword"
## One animation per blow of the combo. The last blow is heavy.
var animations: Array[StringName] = [&"attack_1", &"attack_2", &"attack_3"]
## Length of one blow, and the time until the next may start.
var seconds: float = 0.32
var pause: float = 0.28
var strike_after: float = 0.1
## Multiplies the reach of the character.
var reach: float = 1.0
var heavy_factor: float = 2.0
var knockback: float = 3.5
var heavy_knockback: float = 7.0
## Step towards the target, in meters per second.
var lunge: float = 2.0
## Hits all around instead of only in front.
var hits_around: bool = false
var sound: StringName = &"swing"


static func make(title: String, blows: Array[StringName], values: Dictionary[StringName, Variant] = {}) -> BFMeleeStyle:
	var result: BFMeleeStyle = BFMeleeStyle.new()
	result.display_name = title
	result.animations = blows
	for key: StringName in values:
		result.set(key, values[key])
	return result


static func of(character: BFCharacter) -> BFMeleeStyle:
	var found: BFMeleeStyle = BF.api.registry.get_entry(&"melee_styles", character.def.melee_style)
	return found if found != null else BF.api.registry.get_entry(&"melee_styles", &"core.sword") as BFMeleeStyle
