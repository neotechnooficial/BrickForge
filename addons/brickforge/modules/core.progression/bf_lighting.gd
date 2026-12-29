@tool
class_name BFLighting
extends RefCounted
## Light presets for levels and editors.

## name -> [sky top, horizon, ambient energy, sun color, sun energy, sun pitch in degrees, color below the horizon]
const PRESETS: Dictionary[String, Array] = {
	"day": [Color("3f8fe0"), Color("cfe6f5"), 0.9, Color("fff4dc"), 1.15, -52.0],
	"sunset": [Color("4a4a8c"), Color("ff9e5e"), 0.8, Color("ffb070"), 1.1, -20.0],
	"night": [Color("060a1c"), Color("1c2a4e"), 0.55, Color("9db8ff"), 0.45, -45.0],
	"interior": [Color("2a2624"), Color("4a4038"), 1.0, Color("ffe2b8"), 0.7, -70.0],
	"sky": [Color("4f7fd0"), Color("ffe2c0"), 0.95, Color("ffe0b0"), 1.15, -38.0, Color("f7efe6")],
	"space": [Color("000004"), Color("0a0618"), 0.6, Color("ffffff"), 1.0, -40.0],
}


## Players can switch shadows off in the options.
static var has_shadows: bool = true


static func make_environment(preset: String, fog_density: float = 0.0) -> WorldEnvironment:
	var values: Array = PRESETS.get(preset, PRESETS["day"])
	var sky_material: ProceduralSkyMaterial = ProceduralSkyMaterial.new()
	sky_material.sky_top_color = values[0]
	sky_material.sky_horizon_color = values[1]
	sky_material.ground_horizon_color = values[1]
	sky_material.ground_bottom_color = values[6] if values.size() > 6 else (values[1] as Color).darkened(0.5)
	var sky: Sky = Sky.new()
	sky.sky_material = sky_material
	var environment: Environment = Environment.new()
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	environment.ambient_light_energy = values[2]
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.glow_enabled = true
	environment.glow_intensity = 0.4
	environment.fog_enabled = fog_density > 0.0
	environment.fog_density = fog_density
	environment.fog_light_color = values[1]
	var node: WorldEnvironment = WorldEnvironment.new()
	node.environment = environment
	return node


static func make_sun(preset: String) -> DirectionalLight3D:
	var values: Array = PRESETS.get(preset, PRESETS["day"])
	var pitch: float = values[5]
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.light_color = values[3]
	sun.light_energy = values[4]
	sun.rotation_degrees = Vector3(pitch, -35.0, 0.0)
	sun.shadow_enabled = has_shadows
	sun.add_to_group(&"bf_sun")
	sun.directional_shadow_max_distance = 60.0
	return sun
