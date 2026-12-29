@tool
class_name BFPropLight
extends Resource
## Lamp inside a prop.

@export var position: Vector3 = Vector3(0.0, 1.0, 0.0)
@export var color: Color = Color("ffd9a0")
@export_range(0.0, 16.0) var energy: float = 1.5
@export_range(0.1, 30.0) var radius: float = 5.0
@export_enum("on", "off", "blink", "flicker", "cycle") var pattern: String = "on"
## Length of one blink or cycle.
@export_range(0.1, 60.0) var seconds: float = 1.0
## Part of the cycle in which the lamp is on, from 0 to 1. A traffic light uses 0-0.5, 0.5-0.6 and 0.6-1.
@export_range(0.0, 1.0) var on_from: float = 0.0
@export_range(0.0, 1.0) var on_to: float = 0.5
## Bricks of this moving group glow while the lamp is on.
@export var glow_group: StringName = &""
@export var name: StringName = &""


## Brightness at a moment, from 0 to 1.
func get_brightness(clock: float) -> float:
	match pattern:
		"off":
			return 0.0
		"flicker":
			return 0.85 + 0.15 * sin(clock * 13.0) * sin(clock * 7.3)
		"blink":
			return 1.0 if fposmod(clock / seconds, 1.0) < 0.5 else 0.0
		"cycle":
			var phase: float = fposmod(clock / seconds, 1.0)
			return 1.0 if phase >= on_from and phase < on_to else 0.0
	return 1.0
