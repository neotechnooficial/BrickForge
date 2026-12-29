@tool
class_name BFWidgetAnimation
extends Resource
## Keyframes that play when the value of a widget changes.

@export_enum("idle", "change", "increase", "decrease", "show", "hide") var state: String = "change"
@export_range(0.05, 5.0, 0.05) var seconds: float = 0.3
## Each key: {"t": 0..1, "offset": Vector2, "scale": Vector2, "rotation": degrees, "color": Color, "frame": int}. Missing values stay neutral.
@export var keys: Array[Dictionary] = []


static func pop(on_state: String, strength: float = 1.3, length: float = 0.25) -> BFWidgetAnimation:
	var result: BFWidgetAnimation = BFWidgetAnimation.new()
	result.state = on_state
	result.seconds = length
	result.keys = [{"t": 0.0}, {"t": 0.35, "scale": Vector2.ONE * strength}, {"t": 1.0}]
	return result


func sample(progress: float) -> Dictionary:
	var result: Dictionary = {"offset": Vector2.ZERO, "scale": Vector2.ONE, "rotation": 0.0, "color": Color.WHITE}
	if keys.is_empty():
		return result
	var before: Dictionary = keys[0]
	var after: Dictionary = keys[-1]
	for index: int in range(1, keys.size()):
		if progress <= float(keys[index].get("t", 1.0)):
			before = keys[index - 1]
			after = keys[index]
			break
		before = keys[index]
	var start: float = before.get("t", 0.0)
	var end: float = after.get("t", 1.0)
	var weight: float = clampf((progress - start) / (end - start), 0.0, 1.0) if end > start else 1.0
	for key: String in result:
		result[key] = lerp(before.get(key, result[key]), after.get(key, result[key]), weight)
	return result


## Frame of an image at this moment, or -1.
func get_frame(progress: float) -> int:
	var result: int = -1
	for key: Dictionary in keys:
		if key.has("frame") and float(key.get("t", 0.0)) <= progress:
			result = int(key["frame"])
	return result


## Ready-made animations for the editor: name -> keys.
static func get_presets() -> Dictionary[String, Array]:
	return {
		"Pop": [{"t": 0.0}, {"t": 0.35, "scale": Vector2.ONE * 1.3}, {"t": 1.0}],
		"Shake": [{"t": 0.0}, {"t": 0.2, "offset": Vector2(8, 0)}, {"t": 0.4, "offset": Vector2(-8, 0)}, {"t": 0.6, "offset": Vector2(6, 0)}, {"t": 0.8, "offset": Vector2(-4, 0)}, {"t": 1.0}],
		"Flash red": [{"t": 0.0, "color": Color(1.0, 0.3, 0.3)}, {"t": 1.0}],
		"Fade in": [{"t": 0.0, "color": Color(1.0, 1.0, 1.0, 0.0)}, {"t": 1.0}],
		"Fade out": [{"t": 0.0}, {"t": 1.0, "color": Color(1.0, 1.0, 1.0, 0.0)}],
		"Drop in": [{"t": 0.0, "offset": Vector2(0, -120)}, {"t": 0.7, "offset": Vector2(0, 8)}, {"t": 1.0}],
		"Slide out": [{"t": 0.0}, {"t": 1.0, "offset": Vector2(-300, 0)}],
		"Wiggle": [{"t": 0.0}, {"t": 0.25, "rotation": 8.0}, {"t": 0.75, "rotation": -8.0}, {"t": 1.0}],
		"Pulse": [{"t": 0.0}, {"t": 0.5, "scale": Vector2.ONE * 1.08}, {"t": 1.0}],
	}
