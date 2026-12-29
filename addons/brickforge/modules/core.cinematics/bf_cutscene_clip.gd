@tool
class_name BFCutsceneClip
extends Resource
## One piece of a cutscene track. The kind of the track decides which values count.

@export_range(0.0, 600.0, 0.05) var start: float = 0.0
@export_range(0.05, 120.0, 0.05) var seconds: float = 2.0

## Place at the start and at the end.
@export var from: Vector3 = Vector3.ZERO
@export var to: Vector3 = Vector3.ZERO
## Points the camera looks at.
@export var look_from: Vector3 = Vector3.UP
@export var look_to: Vector3 = Vector3.UP
## Name of an actor track. The camera follows this actor instead.
@export var follow: String = ""
@export_range(10.0, 120.0, 1.0) var fov: float = 50.0
@export_range(10.0, 120.0, 1.0) var fov_to: float = 50.0
@export_enum("smooth", "linear") var motion: String = "smooth"

## Direction in degrees. Moving actors look where they go.
@export_range(-180.0, 180.0, 1.0) var yaw: float = 0.0
@export_range(-180.0, 180.0, 1.0) var yaw_to: float = 0.0
@export var animation: StringName = &""

@export_multiline var text: String = ""
@export var speaker: String = ""
@export_file("*.ogg", "*.wav", "*.mp3") var voice: String = ""

@export var sound: StringName = &""
@export_range(0.25, 4.0, 0.05) var pitch: float = 1.0
@export var music: StringName = &""

@export var color: Color = Color.BLACK
## 1 hides the picture.
@export_range(0.0, 1.0, 0.05) var cover_from: float = 0.0
@export_range(0.0, 1.0, 0.05) var cover_to: float = 1.0
@export_enum("bricks", "sparkle", "ring", "explosion", "shake") var effect: String = "sparkle"
@export_range(0.1, 10.0, 0.1) var strength: float = 1.0

## Object of the level and what it should do.
@export var object: StringName = &""
@export var action: StringName = &"open"
## Signal for the Logic Graph.
@export var signal_name: StringName = &""


func get_end() -> float:
	return start + seconds


## Progress from 0 to 1, with the chosen motion.
func get_progress(time: float) -> float:
	var progress: float = clampf((time - start) / seconds, 0.0, 1.0)
	return smoothstep(0.0, 1.0, progress) if motion == "smooth" else progress
