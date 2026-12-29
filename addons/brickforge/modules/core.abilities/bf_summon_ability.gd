@tool
class_name BFSummonAbility
extends BFAbility
## Makes a level object appear in front of the character, such as a vehicle or a helper.

## Object type, such as "core.vehicle".
@export var object_type: StringName = &"core.vehicle"
@export var properties: Dictionary[StringName, Variant] = {}
@export var distance: float = 3.0
## Removes the previous one.
@export var only_one: bool = true

var _last: BFLevelObject


func _init() -> void:
	cooldown = 3.0


func on_activate(ctx: BFAbilityContext) -> void:
	var level: BFLevel = BFLevel.current
	if level == null:
		return
	if only_one and is_instance_valid(_last):
		_last.queue_free()
	var place: Vector3 = ctx.character.global_position + ctx.character.facing * distance + Vector3.UP * 0.3
	var data: BFObjectData = BFObjectData.make(object_type, "", place, properties, rad_to_deg(atan2(ctx.character.facing.x, ctx.character.facing.z)))
	_last = level.spawn_object(data)
	ctx.get_vfx().sparkle(place + Vector3.UP, Color.WHITE, 26)
	ctx.play_sound(&"build_done")
	ctx.play_animation(&"cast", 0.5)
