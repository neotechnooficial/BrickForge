@tool
class_name BFShapeshiftAbility
extends BFAbility
## Turns into another character and back.

## Id of the other character.
@export var target: StringName
## 0 lasts until the button is pressed again.
@export_range(0.0, 60.0) var seconds: float = 0.0

const META: StringName = &"shapeshift_home"


func on_activate(ctx: BFAbilityContext) -> void:
	var character: BFCharacter = ctx.character
	var other: BFCharacterDef = BF.api.content.get_item(&"characters", target) as BFCharacterDef
	if other == null:
		return
	var home: BFCharacterDef = character.def
	ctx.get_vfx().sparkle(ctx.get_origin(), Color(0.6, 1.0, 0.6), 24)
	ctx.play_sound(&"magic")
	character.set_definition(other)
	# The other form gets a way back.
	var back: BFShapeshiftBack = BFShapeshiftBack.new()
	back.home = home
	back.input_action = input_action
	back.seconds = seconds
	back.activation = Activation.PASSIVE if seconds > 0.0 else Activation.PRESS
	back.cooldown = 0.5
	back.cooldown_left = 0.5
	back.grants_tags = [&"shapeshift"]
	character.abilities.insert(0, back)
