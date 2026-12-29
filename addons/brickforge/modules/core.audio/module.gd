@tool
extends BFModule


func _register(api: BFApi) -> void:
	var audio: BFAudio = BFAudio.new()
	audio.name = "Audio"
	api.host.add_child(audio)
	api.services.provide(&"audio", audio, BFAudio)
	api.objects.register(&"core.music_zone", "Music Area", "Areas", BFMusicZone)
	for entry: Array in [[&"level_completed", &"win"], [&"boss_defeated", &"boss_win"], [&"quest_finished", &"quest"], [&"race_won", &"quest"], [&"out_of_lives", &"defeat"]] as Array[Array]:
		api.events.subscribe(entry[0] as StringName, func(_event: BFEvent) -> void: audio.music.play_stinger(entry[1] as StringName))
	api.events.subscribe(&"boss_phase_changed", func(event: BFEvent) -> void:
		if int(event.data[&"phase"]) > 0:
			audio.music.play_stinger(&"boss_phase"))
