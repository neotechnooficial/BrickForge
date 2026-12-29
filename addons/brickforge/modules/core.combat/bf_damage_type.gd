@tool
class_name BFDamageType
extends RefCounted
## What a kind of damage does to characters, besides taking hearts.
## Registered in "damage_types" under the ability tag, for example "ice".

var display_name: String = ""
var color: Color = Color.WHITE
## The target cannot act for this long.
var stun_seconds: float = 0.0
## Encases the target in a block of this color while it is stunned.
var freezes: bool = false
## Damage over time: half hearts per tick, seconds between ticks and number of ticks.
var tick_damage: int = 0
var tick_seconds: float = 0.8
var ticks: int = 0
## 0.5 is half speed for [member slow_seconds].
var slow_factor: float = 1.0
var slow_seconds: float = 0.0


static func make(title: String, tint: Color, values: Dictionary[StringName, Variant] = {}) -> BFDamageType:
	var result: BFDamageType = BFDamageType.new()
	result.display_name = title
	result.color = tint
	for key: StringName in values:
		result.set(key, values[key])
	return result


static func find(tag: StringName) -> BFDamageType:
	return BF.api.registry.get_entry(&"damage_types", tag) as BFDamageType if BF.api.registry.has_entry(&"damage_types", tag) else null
