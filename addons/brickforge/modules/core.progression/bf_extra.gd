@tool
class_name BFExtra
extends Resource
## A bonus that players switch on in the Extras menu.

@export var id: StringName
@export var display_name: String = "New Extra"
@export var description: String = ""
@export var group: String = "Extras"
@export var icon: Texture2D
@export var color: Color = Color("d01e1e")
## Registered effect, such as core.studs, core.magnet or core.big_heads.
@export var effect: StringName = &"core.studs"
## Meaning depends on the effect: factor, seconds or size.
@export var value: float = 2.0
@export var unlock: BFUnlockRule = BFUnlockRule.new()


static func make(extra_id: StringName, title: String, text: String, effect_id: StringName, amount: float, price: int) -> BFExtra:
	var extra: BFExtra = BFExtra.new()
	extra.id = extra_id
	extra.display_name = title
	extra.description = text
	extra.effect = effect_id
	extra.value = amount
	extra.unlock = BFUnlockRule.new()
	extra.unlock.kind = BFUnlockRule.Kind.TOKEN
	extra.unlock.price = price
	return extra
