@tool
class_name BFWorldEditor
extends BFLevelPage
## The Level Editor for hubs and open worlds.


func _init() -> void:
	category = &"worlds"
	noun = "world"


func _make_definition() -> BFLevelDef:
	return BFWorldDef.new()


func _make_first_section() -> BFLevelData:
	var data: BFLevelData = BFLevelData.new()
	data.music = &"hub"
	data.add(&"core.block", "ground", Vector3(0.0, -BF.BRICK, 0.0), {&"size": Vector3(64.0, BF.BRICK, 64.0), &"color": Color("5fae5b")})
	data.add(&"core.start", "start", Vector3(0.0, 0.0, 6.0))
	data.add(&"core.travel_point", "town_square", Vector3(4.0, 0.0, 0.0))
	return data


func _build_toolbar() -> void:
	super()
	_section_menu.visible = false
	get_child(0).add_child(BFEditorUI.button("Race: next gate", add_gate, "Select a race start. Every click adds a gate in the middle of the view."))


## Adds a gate in front of the camera and appends it to the selected race.
func add_gate() -> void:
	var race: BFObjectData = _find_selected_race()
	if race == null:
		_status.text = "Select a Race Start first."
		return
	var place: Vector3 = objects.find_place(view.size * 0.5)
	var gate: BFObjectData = BFObjectData.make(&"core.race_gate", level.make_name("%s_gate" % race.name), place)
	objects.add([gate] as Array[BFObjectData], "Add race gate")
	var gates: Array[StringName] = []
	gates.assign(race.properties.get(&"checkpoints", []) as Array)
	gates.append(StringName(gate.name))
	objects.set_property([race] as Array[BFObjectData], &"checkpoints", gates)
	objects.select([race] as Array[BFObjectData])


## The selected race, or the race of the selected gate.
func _find_selected_race() -> BFObjectData:
	if objects.selection.size() != 1:
		return null
	var chosen: BFObjectData = objects.selection[0]
	if chosen.type == &"core.race":
		return chosen
	for object: BFObjectData in level.objects:
		if object.type == &"core.race" and StringName(chosen.name) in (object.properties.get(&"checkpoints", []) as Array):
			return object
	return null
