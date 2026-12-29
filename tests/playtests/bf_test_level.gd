class_name BFTestLevel
extends RefCounted
## Runs a level that exists only in memory, with characters made on the spot.


static func character(id: StringName, tags: Array[StringName] = [], abilities: Array[BFAbility] = []) -> BFCharacterDef:
	var definition: BFCharacterDef = BFCharacterDef.new()
	definition.id = id
	definition.display_name = String(id)
	definition.tags = tags
	definition.abilities = abilities
	BF.api.content.add(&"characters", definition)
	return definition


## A flat floor with a start point. Add objects to the result before calling [method open].
static func data() -> BFLevelData:
	var level: BFLevelData = BFLevelData.new()
	level.id = &"memory"
	level.add(&"core.block", "ground", Vector3(0, -0.48, 0), {&"size": Vector3(40, 0.48, 40)})
	level.add(&"core.start", "start", Vector3.ZERO)
	return level


static func open(tree: SceneTree, level_data: BFLevelData, cast: Array[StringName], free_play: bool = false) -> BFLevel:
	var definition: BFLevelDef = BFLevelDef.new()
	definition.id = &"memory"
	definition.display_name = "Memory"
	definition.sections = ["memory"]
	definition.story_cast = cast
	definition.stud_target = 100000
	definition.minikit_total = 0
	var level: BFLevel = BFLevel.new()
	level.def = definition
	level.data = level_data
	level.is_free_play = free_play
	BF.api.flow.context = {}
	tree.root.add_child(level)
	return level


## Removes characters made for tests.
static func forget(ids: Array[StringName]) -> void:
	for id: StringName in ids:
		BF.api.content.remove(&"characters", id)


## The small level of the first milestone. It belongs to the tests, not to the example game.
static func add_slice() -> void:
	BF.api.content.add(&"levels", load("res://tests/content/slice/slice.tres") as BFLevelDef)
	# Tests of the menus do not start in the town of the example game.
	BF.api.config.module_settings.erase(&"core.world")


static func remove_slice() -> void:
	BF.api.content.remove(&"levels", &"slice")
