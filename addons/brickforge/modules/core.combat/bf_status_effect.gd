@tool
class_name BFStatusEffect
extends RefCounted
## Burning, frozen or slowed: something that lasts for a while on a character.

var tag: StringName
var type: BFDamageType
var source: BFCharacter
var time_left: float = 0.0
var tick_wait: float = 0.0
var ticks_left: int = 0
var shell: Node3D


static func start(character: BFCharacter, damage_tag: StringName, damage: BFDamageType, from: BFCharacter) -> BFStatusEffect:
	var effect: BFStatusEffect = BFStatusEffect.new()
	effect.tag = damage_tag
	effect.type = damage
	effect.source = from
	effect.ticks_left = damage.ticks
	effect.tick_wait = damage.tick_seconds
	effect.time_left = maxf(maxf(damage.stun_seconds, damage.slow_seconds), damage.ticks * damage.tick_seconds)
	if damage.stun_seconds > 0.0:
		character.daze(damage.stun_seconds)
	if damage.freezes:
		var box: BoxMesh = BoxMesh.new()
		box.size = Vector3(character.def.radius * 2.6, character.def.height * 1.05, character.def.radius * 2.6)
		effect.shell = BFShape.mesh(box, Color(damage.color, 0.45), Vector3.UP * box.size.y * 0.5)
		character.add_child(effect.shell)
	return effect


## Returns false when the effect is over.
func update(character: BFCharacter, delta: float) -> bool:
	time_left -= delta
	if ticks_left > 0:
		tick_wait -= delta
		if tick_wait <= 0.0:
			tick_wait = type.tick_seconds
			ticks_left -= 1
			BFVfx.get_default().sparkle(character.global_position + Vector3.UP * character.def.height * 0.6, type.color, 6)
			character.lose_health(type.tick_damage, source)
	return time_left > 0.0 and character.is_alive()


func stop() -> void:
	if is_instance_valid(shell):
		shell.queue_free()
