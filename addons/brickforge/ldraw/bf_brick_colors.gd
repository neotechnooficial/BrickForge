@tool
class_name BFBrickColors
extends RefCounted
## Brick colors from the LDraw color table, with materials for every finish.

const TABLE: String = "res://addons/brickforge/ldraw/colors.json"
const FALLBACK: Color = Color("ff00ff")

## Color code -> {"name", "color", "finish"}.
static var _table: Dictionary[int, Dictionary] = {}
static var _materials: Dictionary[int, StandardMaterial3D] = {}


static func get_codes() -> Array[int]:
	_load()
	return _table.keys()


static func get_color(code: int) -> Color:
	if code < 0:
		return Color.hex((((-1 - code) & 0xFFFFFF) << 8) | 0xFF)
	_load()
	return _table[code]["color"] if _table.has(code) else FALLBACK


static func get_color_name(code: int) -> String:
	_load()
	return _table[code]["name"] if _table.has(code) else "Color %d" % code


## "solid", "transparent", "chrome", "metal", "pearl", "rubber" or "glow".
static func get_finish(code: int) -> String:
	_load()
	return _table[code]["finish"] if _table.has(code) else "solid"


static func find_by_name(name: String) -> int:
	_load()
	for code: int in _table:
		if str(_table[code]["name"]).nocasecmp_to(name) == 0:
			return code
	return 15


## Closest solid color.
static func find_nearest(color: Color) -> int:
	_load()
	var best: int = 15
	var best_distance: float = INF
	for code: int in _table:
		if _table[code]["finish"] != "solid":
			continue
		var other: Color = _table[code]["color"]
		var distance: float = Vector3(color.r - other.r, color.g - other.g, color.b - other.b).length_squared()
		if distance < best_distance:
			best = code
			best_distance = distance
	return best


static func get_material(code: int) -> StandardMaterial3D:
	if not _materials.has(code):
		_materials[code] = make_material(get_color(code), get_finish(code))
	return _materials[code]


static func make_material(color: Color, finish: String) -> StandardMaterial3D:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.32
	match finish:
		"transparent":
			material.albedo_color.a = 0.5
			material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			material.roughness = 0.08
		"chrome":
			material.metallic = 1.0
			material.roughness = 0.06
		"metal":
			material.metallic = 0.8
			material.roughness = 0.3
		"pearl":
			material.metallic = 0.35
			material.roughness = 0.35
		"rubber":
			material.roughness = 0.9
		"glow":
			material.emission_enabled = true
			material.emission = color
	return material


## Material for meshes whose colors are stored per vertex.
static var _vertex_materials: Dictionary[String, StandardMaterial3D] = {}


static func get_vertex_material(finish: String = "solid") -> StandardMaterial3D:
	if not _vertex_materials.has(finish):
		var material: StandardMaterial3D = make_material(Color.WHITE, finish)
		material.vertex_color_use_as_albedo = true
		material.vertex_color_is_srgb = true
		_vertex_materials[finish] = material
	return _vertex_materials[finish]


static func _load() -> void:
	if not _table.is_empty():
		return
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(TABLE)) if FileAccess.file_exists(TABLE) else null
	if data is Dictionary:
		for key: String in data as Dictionary:
			var row: Array = data[key]
			_table[key.to_int()] = {"name": row[0], "color": Color(str(row[1])), "finish": row[2]}
	if _table.is_empty():
		_table[15] = {"name": "White", "color": Color.WHITE, "finish": "solid"}


## Converts LDConfig.ldr into the table format.
static func parse_config(text: String) -> Dictionary:
	var result: Dictionary = {}
	for line: String in text.split("\n"):
		var words: PackedStringArray = line.strip_edges().split(" ", false)
		if words.size() < 9 or words[1] != "!COLOUR":
			continue
		var code: String = words[words.find("CODE") + 1]
		var value: String = words[words.find("VALUE") + 1]
		var finish: String = "solid"
		if "CHROME" in words:
			finish = "chrome"
		elif "METAL" in words:
			finish = "metal"
		elif "PEARLESCENT" in words:
			finish = "pearl"
		elif "RUBBER" in words:
			finish = "rubber"
		elif "LUMINANCE" in words:
			finish = "glow"
		elif "ALPHA" in words:
			finish = "transparent"
		if code not in ["16", "24"]:
			result[code] = [words[2].replace("_", " "), value, finish]
	return result
