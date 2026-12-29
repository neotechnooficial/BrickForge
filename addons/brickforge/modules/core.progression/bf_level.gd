class_name BFLevel
extends BFLevelBase
## Runs a level: builds the section, spawns the party, checks objectives and finishes.

signal finished

const SCENE: String = "res://addons/brickforge/runtime/level.tscn"

static var current: BFLevel

var def: BFLevelDef
var data: BFLevelData
var section: int = 0
var session: BFSession
var party: Array[BFCharacter] = []
var objectives: BFObjectiveTracker
var challenges: BFChallenges
var logic: BFLogicRunner
var partner_brain: BFPartnerBrain
var camera: Camera3D
var is_finished: bool = false
## Name of the last checkpoint object.
var start_position: Vector3 = Vector3.ZERO

var _objects: Dictionary[StringName, BFLevelObject] = {}


## Opens a level through the scene flow.
static func open(level_id: StringName, free_play: bool = false, options: Dictionary = {}) -> Error:
	var context: Dictionary = {&"level": level_id, &"free_play": free_play, &"section": 0}
	# A restart during a play-test keeps its options.
	if BF.api.flow.context.has(&"playtest"):
		context[&"playtest"] = BF.api.flow.context[&"playtest"]
	context.merge(options, true)
	return BF.api.flow.go_to(SCENE, BFFlowService.State.LEVEL, context)


func _enter_tree() -> void:
	current = self


func _exit_tree() -> void:
	if current == self:
		current = null
	if BFSession.current == session:
		BFSession.current = null
	BF.api.camera.clear_targets()


func _ready() -> void:
	var context: Dictionary = BF.api.flow.context
	if def == null:
		def = _find_def(StringName(str(context.get(&"level", ""))))
	if def == null:
		BFLog.error(&"level", "Unknown level '%s'." % context.get(&"level", ""))
		return
	is_free_play = context.get(&"free_play", is_free_play)
	section = context.get(&"section", section)
	var test: Dictionary = context.get(&"playtest", {})
	if test.get(&"section", -1) == section:
		data = test[&"data"]
	if data == null:
		data = def.load_section(section)
	if data == null:
		BFLog.error(&"level", "Level '%s' has no section %d." % [def.id, section])
		return
	_start_session(context)
	build(data)
	if test.has(&"start"):
		start_position = test[&"start"]
	_spawn_party(context)
	_start_camera()
	objectives = BFObjectiveTracker.new(self)
	add_child(objectives)
	challenges = BFChallenges.new(self)
	add_child(challenges)
	add_child(BFGuide.new(self))
	logic = BFLogicRunner.new(data.logic, self)
	add_child(logic)
	BFAudio.get_default().play_music(data.music)
	BF.api.events.emit(&"level_started", {&"level": self, &"id": def.id, &"section": section})
	_start_playtest(test)


func _find_def(id: StringName) -> BFLevelDef:
	return BF.api.content.get_item(&"levels", id) as BFLevelDef


## Starts this level again from the beginning.
func restart() -> void:
	open(def.id, is_free_play)


func _start_playtest(test: Dictionary) -> void:
	if test.get(&"god", false):
		BF.api.events.subscribe(&"character_damaged", _shield_party)
	if test.get(&"overlay", false):
		add_child(BFPlaytestOverlay.new(self))


## God mode of play-tests.
func _shield_party(event: BFEvent) -> void:
	if event.data[&"character"] in party:
		event.cancel()


func _start_session(context: Dictionary) -> void:
	session = context.get(&"session") as BFSession
	if session == null:
		session = BFSession.new()
		session.level_id = def.id
		session.is_free_play = is_free_play
		session.stud_target = def.stud_target
		session.totals.assign(def.collectible_totals)
		if def.minikit_total > 0:
			session.totals[&"core.minikit"] = def.minikit_total
		(BF.service(&"progress") as BFProgress).prepare_session(session)
	BFSession.current = session


## Creates all objects of a section.
func build(level_data: BFLevelData) -> void:
	add_child(BFLighting.make_environment(level_data.environment, level_data.fog_density))
	add_child(BFLighting.make_sun(level_data.environment))
	add_child(BFStudField.new(self))
	if level_data.bricks.size() > 0:
		_build_bricks(level_data.bricks)
	for object: BFObjectData in level_data.objects:
		spawn_object(object)


## Merges the bricks of the section into few meshes with one collision body per block.
func _build_bricks(bricks: BFBrickSet) -> void:
	add_child(BFBrickBaker.make_node(bricks))
	var body: StaticBody3D = StaticBody3D.new()
	body.collision_layer = BF.LAYER_WORLD
	body.collision_mask = 0
	add_child(body)
	for indices: PackedInt32Array in BFBrickBaker.get_chunks(bricks).values():
		var shape: CollisionShape3D = CollisionShape3D.new()
		shape.shape = BFBrickBaker.make_static_shape(bricks, indices)
		body.add_child(shape)


func spawn_object(object: BFObjectData) -> BFLevelObject:
	var node: BFLevelObject = BF.api.objects.instantiate(object)
	if node == null:
		return null
	node.level = self
	if not node.object_name.is_empty():
		_objects[node.object_name] = node
	if node is BFLevelStart:
		start_position = object.transform.origin
	add_child(node)
	return node


func find_object(wanted: StringName) -> BFLevelObject:
	var node: Variant = _objects.get(wanted)
	return node if is_instance_valid(node) else null


## All living objects by name.
func get_objects() -> Dictionary[StringName, BFLevelObject]:
	for object_id: StringName in _objects.keys():
		if not is_instance_valid(_objects[object_id]):
			_objects.erase(object_id)
	return _objects


func get_kill_height() -> float:
	return data.kill_height if data != null else -INF


func get_party() -> Array[BFCharacter]:
	return party


func get_partner_brain() -> BFPartnerBrain:
	return partner_brain


## What players should do now, for the HUD.
func get_objective_text() -> String:
	return objectives.get_text() if objectives != null else ""


## Extra dots on the map: [[place, color], ...]
func get_map_markers() -> Array[Array]:
	return []


func _spawn_party(context: Dictionary) -> void:
	var cast: Array[StringName] = []
	cast.assign(context.get(&"cast", []))
	if cast.is_empty() and not is_free_play:
		cast = data.cast.duplicate()
	if cast.is_empty():
		cast = (BF.service(&"party_rules") as BFPartyRules).choose_cast(def, is_free_play)
	if BF.api.players.get_players().is_empty():
		BF.api.players.join(BFPlayer.KEYBOARD)
	partner_brain = BFPartnerBrain.new(self)
	add_child(partner_brain)
	for index: int in cast.size():
		var definition: BFCharacterDef = BF.api.content.get_item(&"characters", cast[index]) as BFCharacterDef
		if definition == null:
			BFLog.error(&"level", "Unknown character '%s'." % cast[index])
			continue
		add_party_member(definition, start_position + Vector3(0.9 * (index % 3) - 0.9, 0.1, 0.9 * floorf(index / 3.0)))
	for player: BFPlayer in BF.api.players.get_players():
		give_party(player)
	BF.api.players.allow_drop_in = true
	BF.api.events.subscribe(&"player_joined", _on_player_joined)


func add_party_member(definition: BFCharacterDef, point: Vector3) -> BFCharacter:
	var character: BFCharacter = BFCharacter.create(definition)
	party.append(character)
	add_child(character)
	character.global_position = point
	character.safe_position = point
	return character


## Free Play: brings an unlocked character that is not in the party. It replaces the one being played.
func swap_in(player: BFPlayer, id: StringName) -> bool:
	for member: BFCharacter in party:
		if member.def.id == id:
			return BF.api.players.swap_to(player, member) == OK
	var definition: BFCharacterDef = BF.api.content.get_item(&"characters", id) as BFCharacterDef
	var previous: BFCharacter = player.active_character as BFCharacter
	if definition == null or previous == null or not previous.is_alive() or previous.mode not in [BFCharacter.Mode.NORMAL, BFCharacter.Mode.CUSTOM]:
		return false
	previous.stop_using()
	previous.set_definition(definition)
	BFVfx.get_default().sparkle(previous.global_position + Vector3.UP, Color.WHITE, 24)
	BF.api.events.emit(&"character_swapped", {&"player": player, &"from": previous, &"to": previous})
	return true


## Chooses a character that fulfills a requirement: first from the party, then from all unlocked ones.
func swap_to_matching(player: BFPlayer, required: BFTagRequirement) -> bool:
	for member: BFCharacter in party:
		if member.get_player() == null and member.is_alive() and required.matches(member.get_tags()):
			return BF.api.players.swap_to(player, member) == OK
	for id: StringName in (BF.service(&"progress") as BFProgress).get_unlocked_characters():
		if required.matches((BF.api.content.get_item(&"characters", id) as BFCharacterDef).get_all_tags()):
			return swap_in(player, id)
	return false


func give_party(player: BFPlayer) -> void:
	var nodes: Array[Node] = []
	nodes.assign(party)
	BF.api.players.set_party(player, nodes)


func _on_player_joined(event: BFEvent) -> void:
	var player: BFPlayer = event.data[&"player"]
	var is_everybody_taken: bool = party.all(func(member: BFCharacter) -> bool: return member.get_player() != null)
	if is_everybody_taken and not party.is_empty():
		# More players than characters: the new one gets a second copy.
		add_party_member(party[player.index % party.size()].def, party[0].global_position + Vector3(0.8, 0.2, 0.0))
	give_party(player)


func _start_camera() -> void:
	camera = Camera3D.new()
	camera.fov = 55.0
	add_child(camera)
	camera.global_position = start_position + data.camera_offset
	camera.make_current()
	var follow: BFCameraFollow = BFCameraFollow.new()
	follow.offset = data.camera_offset
	BF.api.camera.attach(camera)
	BF.api.camera.set_mode(follow)


func _physics_process(delta: float) -> void:
	if session == null:
		return
	session.seconds += delta
	BF.api.camera.set_targets(get_camera_targets())
	for character: BFCharacter in party:
		if (character.is_alive() or character.is_down()) and character.riding == null and character.global_position.y < data.kill_height:
			character.defeat()


## Characters that players control, or the whole party when there are none.
func get_camera_targets() -> Array[Node3D]:
	var targets: Array[Node3D] = []
	for player: BFPlayer in BF.api.players.get_players():
		if is_instance_valid(player.active_character):
			targets.append(player.active_character as Node3D)
	return targets


## Levels show their intro every time.
func wants_intro() -> bool:
	return not def.intro.is_empty()


## Continues with the next section, or ends the level.
func complete() -> void:
	if is_finished:
		return
	is_finished = true
	for character: BFCharacter in party:
		character.intent.clear()
		character.play_action(character.def.victory, 2.0)
	if section + 1 < def.sections.size():
		BF.api.events.emit(&"section_completed", {&"id": def.id, &"section": section})
		var cast: Array[StringName] = []
		for character: BFCharacter in party:
			cast.append(character.def.id)
		open(def.id, is_free_play, {&"section": section + 1, &"session": session, &"cast": cast})
		return
	if not BF.api.events.emit(&"level_ending", {&"level": self}).is_cancelled():
		finish()


## Stores the results. An outro that cancelled "level_ending" calls this when it is over.
func finish() -> void:
	challenges.finish_level()
	BFAudio.get_default().play(&"fanfare")
	var result: Dictionary = (BF.service(&"progress") as BFProgress).finish_level(def, session)
	if BFSuperStory.get_default().on_level_completed(session):
		return
	BF.api.events.emit(&"level_completed", {&"id": def.id, &"result": result})
	finished.emit()
