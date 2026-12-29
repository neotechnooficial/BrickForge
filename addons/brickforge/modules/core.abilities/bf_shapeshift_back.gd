@tool
class_name BFShapeshiftBack
extends BFAbility
## Given to a changed character by [BFShapeshiftAbility].

var home: BFCharacterDef
var seconds: float = 0.0


func on_activate(ctx: BFAbilityContext) -> void:
	ctx.get_vfx().sparkle(ctx.get_origin(), Color(0.6, 1.0, 0.6), 24)
	ctx.character.set_definition(home)


func on_passive_tick(ctx: BFAbilityContext, delta: float) -> void:
	seconds -= delta
	if seconds <= 0.0:
		on_activate.call_deferred(ctx)
		seconds = INF
