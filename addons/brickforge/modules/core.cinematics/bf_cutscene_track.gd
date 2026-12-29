@tool
class_name BFCutsceneTrack
extends Resource
## One row of the timeline.

## Kind -> values of a clip that matter for it.
const FIELDS: Dictionary[String, Array] = {
	"camera": [&"from", &"to", &"look_from", &"look_to", &"follow", &"fov", &"fov_to", &"motion"],
	"actor": [&"from", &"to", &"yaw", &"yaw_to", &"animation", &"motion"],
	"prop": [&"from", &"to", &"yaw", &"yaw_to", &"motion"],
	"subtitle": [&"speaker", &"text", &"voice", &"sound", &"pitch"],
	"sound": [&"sound", &"pitch"],
	"music": [&"music"],
	"fade": [&"color", &"cover_from", &"cover_to"],
	"effect": [&"effect", &"from", &"color", &"strength"],
	"event": [&"object", &"action", &"signal_name"],
}

@export_enum("camera", "actor", "prop", "subtitle", "sound", "music", "fade", "effect", "event") var kind: String = "camera"
## Name in the timeline. Camera clips follow actors by this name.
@export var title: String = "Camera"
## Character of an actor track.
@export var character: StringName = &""
@export_file("*.tres") var prop: String = ""
@export var clips: Array[BFCutsceneClip] = []


## Last clip that has started, or the first one before that.
func get_clip(time: float) -> BFCutsceneClip:
	var found: BFCutsceneClip = null
	for clip: BFCutsceneClip in clips:
		if found == null or (clip.start <= time and (clip.start >= found.start or found.start > time)):
			found = clip
	return found


## The clip that runs right now, or null.
func get_running(time: float) -> BFCutsceneClip:
	for clip: BFCutsceneClip in clips:
		if time >= clip.start and time < clip.get_end():
			return clip
	return null
