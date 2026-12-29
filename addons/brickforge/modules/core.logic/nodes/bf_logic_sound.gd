@tool
extends BFLogicNode
## Plays a sound, changes the music, or plays a stinger over it.
## Tunes: title, hub, adventure, sky, castle, boss. Stingers: win, boss_win, boss_phase, quest, defeat.

@export_enum("sound", "music", "stinger") var kind: String = "sound"
@export var sound: StringName = &"build_done"


func describe() -> String:
	return "%s %s" % [kind, sound]


func _run(_input: int, data: Dictionary) -> void:
	if kind == "music":
		BFAudio.get_default().play_music(sound)
	elif kind == "stinger":
		BFAudio.get_default().music.play_stinger(sound)
	else:
		BFAudio.get_default().play(sound)
	go(0, data)
