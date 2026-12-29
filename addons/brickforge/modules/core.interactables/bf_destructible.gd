@tool
class_name BFDestructible
extends BFLevelObject
## Breaks into bricks and studs.

## Kind -> ability tag that can destroy it. Modules may add kinds.
static var kinds: Dictionary[StringName, StringName] = {
	&"normal": &"", &"silver": &"explosive", &"gold": &"laser", &"magic": &"magic", &"ice": &"heat",
	&"cracked": &"super_strength", &"heavy": &"big_fig", &"unbreakable": &"-",
}
const KIND_COLORS: Dictionary[StringName, Color] = {
	&"silver": Color("c8ccd4"), &"gold": Color("e8b923"), &"magic": Color("b05cff"),
	&"ice": Color(0.6, 0.88, 1.0, 0.75), &"cracked": Color("8a7a66"), &"heavy": Color("5a6b4a"),
}

@export_enum("normal", "silver", "gold", "magic", "ice", "cracked", "heavy", "unbreakable") var kind: String = "normal"
## Any other tag that is needed. Replaces the tag of the kind.
@export var custom_tag: StringName = &""
@export_range(1, 50) var hits: int = 1
@export var size: Vector3 = Vector3(0.8, 0.96, 0.8)
@export var color: Color = Color("b5651d")
## Value of the studs that fly out.
@export var studs: int = 100
@export_range(0.0, 1.0, 0.05) var heart_chance: float = 0.05
## Id of a collectible type hidden inside.
@export var contains: StringName = &""
@export_enum("fly", "chunks", "collapse") var burst: String = "fly"
## Prop that can be built from the pieces. A build pile stays behind.
@export_file("*.tres") var rebuild_prop: String = ""
## Prop to show instead of a plain brick block.
@export_file("*.tres") var prop: String = ""

var _hits_left: int = 1
var _hurtbox: BFHurtbox
var _visual: Node3D


func _ready() -> void:
	_hits_left = hits
	_visual = BFObjectVisuals.make(prop, size, KIND_COLORS.get(StringName(kind), color))
	add_child(_visual)
	size = BFObjectVisuals.get_size(prop, size)
	add_child(BFObjectVisuals.make_body(prop, size, BF.LAYER_OBJECTS))
	_hurtbox = BFHurtbox.attach(self, size, take_hit)
	_hurtbox.filter = reacts_to


func get_needed_tag() -> StringName:
	return custom_tag if not custom_tag.is_empty() else kinds.get(StringName(kind), &"")


func reacts_to(tags: Array[StringName]) -> bool:
	var needed: StringName = get_needed_tag()
	return needed.is_empty() or needed in tags


func take_hit(hit: BFHit) -> void:
	if not is_enabled:
		return
	# Strong characters break cracked and heavy things with their fists.
	var tags: Array[StringName] = hit.tags.duplicate()
	if hit.source != null and not hit.is_projectile:
		for tag: StringName in [&"super_strength", &"big_fig"] as Array[StringName]:
			if hit.source.has_tag(tag):
				tags.append(tag)
	if not reacts_to(tags):
		BFVfx.get_default().sparkle(hit.position, Color.WHITE, 3)
		return
	_hits_left -= maxi(hit.amount, 1) if hits > 1 else 1
	if _hits_left <= 0:
		destroy(hit.source)
		return
	var tween: Tween = create_tween()
	tween.tween_property(_visual, ^"scale", Vector3.ONE * 0.92, 0.05)
	tween.tween_property(_visual, ^"scale", Vector3.ONE, 0.08)


func destroy(by: BFCharacter = null) -> void:
	if not is_enabled:
		return
	is_enabled = false
	_hurtbox.is_active = false
	var center: Vector3 = global_position + Vector3.UP * size.y * 0.5
	var amount: int = clampi(int(size.x * size.y * size.z * 14.0), 6, 22)
	var data: BFPropData = BFObjectVisuals.load_prop(prop)
	if data != null:
		BFVfx.get_default().prop_burst(data, global_transform, burst)
	else:
		BFVfx.get_default().brick_burst(center, BFObjectVisuals.get_colors(prop, KIND_COLORS.get(StringName(kind), color)), amount)
	BFAudio.get_default().play_at(&"break", center)
	var field: BFStudField = BFStudField.current
	if field != null:
		field.drop(center, studs)
		if randf() < heart_chance:
			field.drop_heart(center)
	if not contains.is_empty() and level != null:
		var item: BFCollectible = BFCollectible.new()
		item.type_id = contains
		item.key = String(object_name) + "_inside"
		item.level = level
		level.add_effect(item)
		item.global_position = global_position + Vector3.UP * 0.4
	if not rebuild_prop.is_empty() and level != null:
		level.spawn_object(BFObjectData.make(&"core.build_pile", String(object_name) + "_pieces", global_position, {&"prop": rebuild_prop}))
	BF.api.events.emit(&"object_destroyed", {&"object": self, &"character": by})
	send(&"destroyed", {&"character": by})
	queue_free()


func get_logic_events() -> Array[StringName]:
	return [&"destroyed"]


func get_logic_actions() -> Array[StringName]:
	var actions: Array[StringName] = super()
	actions.append(&"destroy")
	return actions


func run_action(action: StringName, argument: Variant = null) -> void:
	if action == &"destroy":
		destroy()
	else:
		super(action, argument)


func describe_for_solver(info: BFSolveInfo) -> void:
	if kind == "unbreakable":
		return
	info.required = BFSolveInfo.tag(get_needed_tag())
	info.reach = 2.5
	info.events = [&"destroyed"]
	info.disappears = true
	info.studs = studs
	if not contains.is_empty():
		info.collectible = contains
		info.key = String(object_name) + "_inside"
