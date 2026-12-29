@tool
class_name BFDayCycle
extends Node
## Lets the light change from morning to night. The time is saved.

## Hour -> light preset. Between two hours the light changes slowly.
const HOURS: Array[Array] = [[0.0, "night"], [5.0, "night"], [7.0, "sunset"], [9.0, "day"], [17.0, "day"], [19.5, "sunset"], [21.0, "night"], [24.0, "night"]]

var minutes: float = 10.0
var hour: float = 9.0

var _sun: DirectionalLight3D
var _environment: Environment
var _phase: String = ""


func _init(sun: DirectionalLight3D, environment: Environment, day_minutes: float) -> void:
	_sun = sun
	_environment = environment
	minutes = day_minutes


func _ready() -> void:
	hour = _get_flags().get("hour", 9.0)
	show_hour(hour)


func _get_flags() -> Dictionary:
	return (BF.service(&"progress") as BFProgress).data()["flags"]


func _process(delta: float) -> void:
	if BF.api.time.is_paused():
		return
	hour = fmod(hour + delta * 24.0 / (minutes * 60.0), 24.0)
	_get_flags()["hour"] = hour
	show_hour(hour)


func show_hour(time: float) -> void:
	var index: int = 0
	while index < HOURS.size() - 2 and time >= float(HOURS[index + 1][0]):
		index += 1
	var weight: float = smoothstep(float(HOURS[index][0]), float(HOURS[index + 1][0]), time)
	var from: Array = BFLighting.PRESETS[HOURS[index][1]]
	var to: Array = BFLighting.PRESETS[HOURS[index + 1][1]]
	var sky: ProceduralSkyMaterial = _environment.sky.sky_material as ProceduralSkyMaterial
	sky.sky_top_color = (from[0] as Color).lerp(to[0] as Color, weight)
	sky.sky_horizon_color = (from[1] as Color).lerp(to[1] as Color, weight)
	sky.ground_horizon_color = sky.sky_horizon_color
	_environment.fog_light_color = sky.sky_horizon_color
	_environment.ambient_light_energy = lerpf(float(from[2]), float(to[2]), weight)
	_sun.light_color = (from[3] as Color).lerp(to[3] as Color, weight)
	_sun.light_energy = lerpf(float(from[4]), float(to[4]), weight)
	_sun.rotation_degrees.x = lerpf(float(from[5]), float(to[5]), weight)
	var phase: String = "night" if time < 6.0 or time >= 20.0 else "day"
	if phase != _phase:
		_phase = phase
		BF.api.events.emit(&"day_phase_changed", {&"phase": phase})
