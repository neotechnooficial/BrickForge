extends GutTest
## World, story map, cutscene timeline and validation in the editor.

var _defs: Array[BFLevelDef] = []


func before_each() -> void:
	BF.api = (BFKernel as BFKernelService).api
	for id: String in ["zz_one", "zz_two", "zz_three"]:
		var def: BFLevelDef = BFLevelDef.new()
		def.id = StringName(id)
		def.display_name = id
		def.order = 900 + _defs.size()
		def.episode = "Z"
		_defs.append(def)
		BF.api.content.add(&"levels", def)


func after_each() -> void:
	for def: BFLevelDef in _defs:
		BF.api.content.remove(&"levels", def.id)
	_defs.clear()


func test_story_map() -> void:
	# The example levels are changed too, so their values are put back.
	var others: Array[Array] = []
	for def: BFLevelDef in BFStoryMap.get_levels():
		others.append([def, def.episode, def.order])
	var map: BFStoryMap = BFStoryMap.new()
	add_child_autofree(map)
	map.connect_levels(&"zz_one", &"zz_two")
	map.connect_levels(&"zz_two", &"zz_three")
	assert_eq(_defs[1].unlock.kind, BFUnlockRule.Kind.STORY)
	assert_eq(_defs[1].unlock.level, &"zz_one")
	map.connect_levels(&"zz_three", &"zz_one")
	assert_eq(_defs[0].unlock.kind, BFUnlockRule.Kind.START, "circles are refused")
	map.history.undo()
	assert_eq(_defs[2].unlock.kind, BFUnlockRule.Kind.START)
	map.arrange([[_defs[0], 0, 50.0], [_defs[1], 1, 0.0], [_defs[2], 0, 10.0]] as Array[Array], PackedStringArray(["Z"]))
	assert_eq(_defs[1].episode, "Episode 2")
	assert_lt(_defs[2].order, _defs[0].order, "higher up comes first")
	map.history.undo()
	assert_eq(_defs[1].episode, "Z")
	await get_tree().process_frame
	for entry: Array in others:
		(entry[0] as BFLevelDef).episode = entry[1]
		(entry[0] as BFLevelDef).order = entry[2]


func test_cutscene_timeline() -> void:
	var page: BFCutscenePage = BFCutscenePage.new()
	add_child_autofree(page)
	page.open(page._make_new())
	page.add_track("actor")
	var film: BFCutscene = page.item as BFCutscene
	var actor: BFCutsceneTrack = film.tracks[1]
	page.add_clip(actor, 1.0)
	actor.clips[0].to = actor.clips[0].from + Vector3(4, 0, 0)
	page.move_clip(actor.clips[0], 1.0, 4.0)
	assert_eq(film.get_length(), 5.0)
	page.refresh()
	page.show_time(3.0)
	var hero: BFCharacter = page.stage.get_actor("Actor") as BFCharacter
	assert_almost_eq(hero.position.x, actor.clips[0].from.x + 2.0, 0.01)
	page.show_time(1.0)
	assert_almost_eq(hero.position.x, actor.clips[0].from.x, 0.01, "scrubbing goes backwards too")
	assert_eq(page.view.camera.transform, page.stage.camera.transform)
	page.history.undo()
	assert_eq(actor.clips[0].seconds, 2.0)
	page.delete_selected()
	assert_eq(actor.clips.size(), 0)
	await get_tree().process_frame
	await get_tree().process_frame


func test_world_editor_adds_gates() -> void:
	var editor: BFWorldEditor = BFWorldEditor.new()
	add_child_autofree(editor)
	editor._open_empty()
	assert_true(editor.definition is BFWorldDef)
	var race: BFObjectData = editor.level.add(&"core.race", "race", Vector3.ZERO)
	editor.objects.rebuild()
	editor.objects.select([race] as Array[BFObjectData])
	editor.add_gate()
	editor.add_gate()
	assert_eq((race.properties[&"checkpoints"] as Array).size(), 2)
	for name: StringName in race.properties[&"checkpoints"]:
		assert_not_null(editor.level.find(String(name)))
	var map: BFWorldMap = BFWorldMap.new()
	add_child_autofree(map)
	map.size = Vector2(400, 400)
	map.show_level(editor.level, 60.0, Vector3.ZERO)
	assert_almost_eq(map.to_world(map.to_map(Vector3(5, 0, 7))).distance_to(Vector3(5, 0, 7)), 0.0, 0.01)
	await get_tree().process_frame


func test_validator_finds_mistakes() -> void:
	var quest: BFQuest = BFQuest.new()
	quest.id = &"zz_quest"
	BF.api.content.add(&"quests", quest)
	_defs[0].unlock_characters = [&"nobody"]
	var report: BFValidator = BFValidator.run(self, false)
	var texts: Array = report.findings.map(func(entry: Array) -> String: return "%s: %s" % [entry[1], entry[2]])
	assert_has(texts, "Level zz_one: Unlock Characters: 'nobody' does not exist.")
	assert_has(texts, "Quest zz_quest: Choose a world.")
	assert_has(texts, "zz_one: Has no sections.")
	BF.api.content.remove(&"quests", &"zz_quest")


func test_the_example_game_has_no_mistakes() -> void:
	for def: BFLevelDef in _defs:
		BF.api.content.remove(&"levels", def.id)
	var report: BFValidator = BFValidator.run(self, false)
	assert_eq(report.count(BFValidator.Kind.ERROR), 0, str(report.findings))
