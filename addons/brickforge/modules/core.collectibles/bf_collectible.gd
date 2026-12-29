@tool
class_name BFCollectible
extends BFLevelObject
## A minikit, brick, token or custom collectible.

@export var type_id: StringName = &"core.minikit"
## Unique in the level. Empty uses the object name.
@export var key: String = ""
## What the collectible gives: the character of a token, or the extra of a red brick.
@export var reward: StringName = &""
## Pieces of loot.
@export_range(1, 100) var amount: int = 1

var _visual: Node3D
var _clock: float = 0.0


func get_key() -> String:
	return key if not key.is_empty() else String(object_name)


func _ready() -> void:
	var type: BFCollectibleType = BFCollectibleType.find(type_id)
	if type == null:
		BFLog.error(&"collectibles", "Unknown collectible type '%s'." % type_id)
		return
	var tint: Color = type.color
	if BFSession.current != null and BFSession.current.is_known(type_id, get_key()):
		tint.a = 0.35
	_visual = _make_visual(type.shape, tint)
	add_child(_visual)


static func _make_visual(shape: String, tint: Color) -> Node3D:
	var root: Node3D = Node3D.new()
	match shape:
		"brick":
			root.add_child(BFShape.brick(Vector3(0.8, 0.32, 0.4), tint, true, tint.a >= 1.0))
		"crate":
			root.add_child(BFShape.brick(Vector3(0.4, 0.32, 0.4), tint))
		"token":
			var coin: MeshInstance3D = BFShape.cylinder(0.34, 0.08, tint, tint.a >= 1.0)
			coin.rotation.x = PI * 0.5
			coin.position.y = 0.35
			root.add_child(coin)
		"ring":
			var torus: TorusMesh = TorusMesh.new()
			torus.inner_radius = 0.22
			torus.outer_radius = 0.36
			var ring: MeshInstance3D = BFShape.mesh(torus, tint, Vector3.UP * 0.35, tint.a >= 1.0)
			ring.rotation.x = PI * 0.5
			root.add_child(ring)
		_:
			root.add_child(BFShape.cylinder(0.26, 0.6, tint, tint.a >= 1.0))
			root.add_child(BFShape.cylinder(0.32, 0.08, Color("d8dce2")))
			var lid: MeshInstance3D = BFShape.cylinder(0.32, 0.08, Color("d8dce2"))
			lid.position.y = 0.62
			root.add_child(lid)
	return root


func _process(delta: float) -> void:
	_clock += delta
	if _visual != null:
		_visual.rotation.y = _clock * 2.0
		_visual.position.y = 0.25 + sin(_clock * 2.5) * 0.08


func _physics_process(_delta: float) -> void:
	if not is_enabled or level == null or not is_visible_in_tree() or _clock < 0.3:
		return
	var character: BFCharacter = level.get_nearest_character(global_position, 1.1)
	if character != null:
		collect(character)


func collect(character: BFCharacter) -> void:
	is_enabled = false
	var is_new: bool = BFSession.current == null or not BFSession.current.is_known(type_id, get_key())
	if BFSession.current != null:
		BFSession.current.collect(type_id, get_key())
	var type: BFCollectibleType = BFCollectibleType.find(type_id)
	if type.scope == BFCollectibleType.Scope.LOOT:
		(BF.service(&"progress") as BFProgress).add_loot(type_id, amount)
	BFAudio.get_default().play(&"collect")
	BFVfx.get_default().sparkle(global_position + Vector3.UP * 0.4, type.color, 26)
	BF.api.events.emit(&"collectible_found", {
		&"type": type_id, &"key": get_key(), &"reward": reward, &"character": character, &"is_new": is_new,
	})
	send(&"collected", {&"character": character})
	queue_free()


func get_logic_events() -> Array[StringName]:
	return [&"collected"]


func describe_for_solver(info: BFSolveInfo) -> void:
	info.required = BFTagRequirement.new()
	info.reach = 1.1
	info.reach_down = 1.5
	info.events = [&"collected"]
	info.collectible = type_id
	info.key = get_key()
