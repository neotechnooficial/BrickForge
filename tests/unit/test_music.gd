extends GutTest
## Tunes, stingers and the logic node that plays them.


func before_each() -> void:
	BF.api = (BFKernel as BFKernelService).api


func test_stingers_are_short_and_play_once() -> void:
	for id: StringName in BFComposer.STINGERS:
		var stream: AudioStreamWAV = BFComposer.compose_stinger(id)
		assert_between(stream.get_length(), 0.8, 3.0, String(id))
		assert_eq(stream.loop_mode, AudioStreamWAV.LOOP_DISABLED)
		var loudest: int = 0
		for at: int in range(0, stream.data.size() - 1, 64):
			loudest = maxi(loudest, absi(stream.data.decode_s16(at)))
		assert_between(loudest, 1000, 31999, "%s can be heard and is not distorted" % id)


func test_special_moments_have_a_stinger() -> void:
	var music: BFMusic = BFAudio.get_default().music
	music.last_stinger = &""
	BF.api.events.emit(&"boss_phase_changed", {&"boss": self, &"phase": 0})
	assert_eq(music.last_stinger, &"", "the start of a boss fight has its own music")
	BF.api.events.emit(&"boss_phase_changed", {&"boss": self, &"phase": 1})
	assert_eq(music.last_stinger, &"boss_phase")


func test_logic_node_changes_the_music() -> void:
	var music: BFMusic = BFAudio.get_default().music
	var before: StringName = music._wanted
	var level: BFLevelBase = autofree(BFLevelBase.new())
	var graph: BFLogicGraph = BFLogicGraph.new()
	var node: BFLogicNode = (load("res://addons/brickforge/modules/core.logic/nodes/bf_logic_sound.gd") as GDScript).new()
	node.runner = autofree(BFLogicRunner.new(graph, level)) as BFLogicRunner
	node.set(&"kind", "music")
	node.set(&"sound", &"castle")
	node._run(0, {})
	assert_eq(music.get_wanted(), &"castle")
	node.set(&"kind", "stinger")
	node.set(&"sound", &"quest")
	node._run(0, {})
	assert_eq(music.last_stinger, &"quest")
	music.play(before)
