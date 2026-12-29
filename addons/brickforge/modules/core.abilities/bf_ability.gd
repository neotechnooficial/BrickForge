@tool
class_name BFAbility
extends Resource
## A power. Extend it and override the on_* methods to create a new one.
## Every character gets a private copy, so an ability may keep its own state.

enum Activation { PRESS, HOLD, TOGGLE, PASSIVE, AIM }

@export var id: StringName
@export var display_name: String
@export var icon: Texture2D
@export var grants_tags: Array[StringName] = []
## "special", "special_alt", "attack", or an action added with [method BFInputApi.register_action].
@export var input_action: StringName = &"special"
@export var activation: BFAbility.Activation = Activation.PRESS
@export var cooldown: float = 0.0
@export var energy_cost: float = 0.0

## Seconds until the ability can be used again.
var cooldown_left: float = 0.0
var is_active: bool = false


func can_activate(_ctx: BFAbilityContext) -> bool:
	return true


func on_activate(_ctx: BFAbilityContext) -> void:
	pass


## Every physics frame while the button is held (HOLD, AIM) or the ability is on (TOGGLE).
func on_hold(_ctx: BFAbilityContext, _delta: float) -> void:
	pass


func on_release(_ctx: BFAbilityContext) -> void:
	pass


func on_passive_tick(_ctx: BFAbilityContext, _delta: float) -> void:
	pass


## Shows the effect in the Character Editor. [param stage] stands at the feet of a figure that looks along +Z.
func preview(stage: Node3D, height: float) -> void:
	var color: Color = get_color()
	var torus: TorusMesh = TorusMesh.new()
	torus.inner_radius = 0.9
	torus.outer_radius = 1.0
	var ring: MeshInstance3D = BFShape.mesh(torus, color, Vector3.UP * height * 0.2, true)
	stage.add_child(ring)
	ring.scale = Vector3.ONE * 0.1
	var tween: Tween = ring.create_tween()
	tween.tween_property(ring, ^"scale", Vector3.ONE * 1.6, 0.45)
	tween.tween_callback(ring.queue_free)


func get_preview_animation() -> StringName:
	return &"cast"


## Color of the ability, or of its first tag.
func get_color() -> Color:
	var own: Variant = get(&"color")
	if own is Color:
		return own
	if BF.api != null and not grants_tags.is_empty():
		var tag: BFAbilityTag = BF.api.content.get_item(&"ability_tags", grants_tags[0]) as BFAbilityTag
		if tag != null:
			return tag.color
	return Color.WHITE


## Flying ball for previews of shots.
static func preview_shot(stage: Node3D, height: float, color: Color, size: float, drop: float) -> void:
	var ball: SphereMesh = SphereMesh.new()
	ball.radius = size
	ball.height = size * 2.0
	var node: MeshInstance3D = BFShape.mesh(ball, color, Vector3.ZERO, true)
	stage.add_child(node)
	var tween: Tween = node.create_tween()
	tween.tween_method(func(part: float) -> void: node.position = Vector3(0.0, height + sin(part * PI) * drop - part * part * drop, 0.4 + part * 5.0), 0.0, 1.0, 0.6)
	tween.tween_callback(node.queue_free)
