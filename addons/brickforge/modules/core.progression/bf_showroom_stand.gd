@tool
class_name BFShowroomStand
extends BFLevelObject
## Shows the reward model of a level. Every minikit adds a part of its bricks.

@export var level_id: StringName = &""
@export var type_id: StringName = &"core.minikit"
## Model to show. Empty uses the vehicle that the minikits unlock.
@export_file("*.tres") var prop: String = ""
@export_range(0.1, 4.0, 0.05) var model_scale: float = 0.5


func _ready() -> void:
	add_child(BFShape.brick(Vector3(2.4, 0.48, 2.4), Color("3a3d46")))
	add_child(BFShape.body(Vector3(2.4, 0.48, 2.4), BF.LAYER_OBJECTS))
	var def: BFLevelDef = BF.api.content.get_item(&"levels", level_id) as BFLevelDef
	var found: int = 0
	var total: int = 1
	if def != null:
		total = maxi(def.minikit_total if type_id == &"core.minikit" else int(def.collectible_totals.get(type_id, 1)), 1)
		if not Engine.is_editor_hint() and level != null:
			found = (BF.service(&"progress") as BFProgress).get_found_count(level_id, type_id)
	var bricks: BFBrickSet = _get_bricks()
	if bricks != null and bricks.size() > 0:
		var share: float = clampf(float(found) / total, 0.0, 1.0) if level != null else 1.0
		var shown: int = ceili(bricks.size() * share)
		if shown > 0:
			var model: Node3D = BFBrickBaker.make_node(bricks, PackedInt32Array(range(shown)), false)
			model.scale = Vector3.ONE * model_scale
			model.position.y = 0.6
			add_child(model)
	var title: String = def.display_name if def != null else String(level_id)
	var label: Label3D = BFShape.label("%s\n%d / %d" % [title, found, total], 0.9)
	label.position.z = 1.25
	add_child(label)


func _get_bricks() -> BFBrickSet:
	var data: BFPropData = BFObjectVisuals.load_prop(prop)
	if data != null:
		return data.bricks
	for id: StringName in BF.api.content.get_ids(&"vehicles"):
		var vehicle: Resource = BF.api.content.get_item(&"vehicles", id)
		var rule: BFUnlockRule = vehicle.get(&"unlock")
		if rule != null and rule.kind == BFUnlockRule.Kind.MINIKIT and rule.level == level_id and vehicle.get(&"model") != null:
			return (vehicle.get(&"model") as BFPropData).bricks
	return null
