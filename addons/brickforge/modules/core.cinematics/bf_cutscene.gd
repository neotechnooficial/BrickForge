@tool
class_name BFCutscene
extends Resource
## A film scene made of tracks. It plays in the running level.

@export var id: StringName
@export var display_name: String = "New Cutscene"
@export var tracks: Array[BFCutsceneTrack] = []
## Level shown while editing. The clips use its coordinates.
@export var stage_level: StringName = &""
@export var stage_section: int = 0
@export var has_letterbox: bool = true
@export var can_skip: bool = true
@export var plays_in_free_play: bool = false
## "Mumbling" replaces voices with funny sounds.
@export_enum("mumbling", "voiced", "silent") var voices: String = "mumbling"


func get_length() -> float:
	var length: float = 0.5
	for track: BFCutsceneTrack in tracks:
		for clip: BFCutsceneClip in track.clips:
			length = maxf(length, clip.get_end())
	return length
