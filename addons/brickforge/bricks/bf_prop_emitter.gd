@tool
class_name BFPropEmitter
extends Resource
## Sound or effect that a prop makes from time to time.

@export var position: Vector3
@export_enum("sound", "sparkle", "smoke") var kind: String = "sound"
## Name of a sound.
@export var sound: StringName = &"switch"
@export var color: Color = Color("ffe08a")
@export_range(0.1, 60.0) var every_seconds: float = 2.0
