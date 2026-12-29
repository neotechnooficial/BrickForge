@tool
class_name ExampleTimeFreezeAbility
extends BFAbility
## Stops time around the character.

@export_range(1.0, 30.0, 0.5) var radius: float = 7.0
@export_range(0.5, 30.0, 0.5) var seconds: float = 5.0
## Bosses are too strong, unless you want otherwise.
@export var affects_bosses: bool = false
@export var color: Color = Color("7fe7ff")


func _init() -> void:
	display_name = "Time Freeze"
	grants_tags = [&"time_freeze"]
	cooldown = 7.0


func on_activate(ctx: BFAbilityContext) -> void:
	ctx.play_animation(&"cast", 0.6)
	ctx.play_sound(&"freeze")
	ctx.shake_camera(0.15)
	var field: ExampleFreezeField = ExampleFreezeField.new()
	field.source = ctx.character
	field.radius = radius
	field.seconds = seconds
	field.affects_bosses = affects_bosses
	field.color = color
	ctx.get_world_root().add_child(field)
	field.start(ctx.character.global_position)
	BF.api.events.emit(&"example.time_freeze.frozen", {&"character": ctx.character, &"position": field.global_position, &"radius": radius, &"seconds": seconds})
