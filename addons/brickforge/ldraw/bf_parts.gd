@tool
class_name BFParts
extends RefCounted
## Finds brick parts by id. Built-in parts come with BrickForge, imported ones live in the project.

const BUILT_IN: String = "res://addons/brickforge/ldraw/parts/"
const IMPORTED: String = "res://game/parts/"
const CATALOG: String = "res://addons/brickforge/ldraw/catalog.json"
const LIBRARY: String = "res://addons/brickforge/ldraw/library"

const THUMBNAILS: String = "res://addons/brickforge/ldraw/thumbnails"

static var _thumbnail_ids: PackedStringArray = PackedStringArray()
static var _parts: Dictionary[String, BFPart] = {}
static var _catalog: Dictionary[String, Dictionary] = {}


## Returns the part, or null when it does not exist.
static func get_part(id: String) -> BFPart:
	if not _parts.has(id):
		var part: BFPart = null
		for folder: String in [IMPORTED, BUILT_IN] as Array[String]:
			if id.is_valid_filename() and ResourceLoader.exists(folder + id + ".res"):
				part = load(folder + id + ".res") as BFPart
				break
		_parts[id] = part
	return _parts[id]


## Group name -> {part id: display name}.
static func get_catalog() -> Dictionary[String, Dictionary]:
	if _catalog.is_empty():
		var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(CATALOG))
		if data is Dictionary:
			for group: String in data as Dictionary:
				_catalog[group] = (data as Dictionary)[group]
		var imported: Dictionary = {}
		for file: String in ResourceLoader.list_directory(IMPORTED) if DirAccess.dir_exists_absolute(IMPORTED) else PackedStringArray():
			var part: BFPart = get_part(file.get_basename())
			if part != null:
				imported[part.id] = part.display_name
		if not imported.is_empty():
			_catalog["Imported"] = imported
	return _catalog


## Small picture of a built-in part, or null.
static func get_thumbnail(id: String) -> Texture2D:
	if _thumbnail_ids.is_empty():
		_thumbnail_ids = PackedStringArray(JSON.parse_string(FileAccess.get_file_as_string(THUMBNAILS + ".json")) as Array)
	var index: int = _thumbnail_ids.find(id)
	if index < 0:
		return null
	var atlas: AtlasTexture = AtlasTexture.new()
	atlas.atlas = load(THUMBNAILS + ".png")
	@warning_ignore("integer_division")
	atlas.region = Rect2(Vector2(index % 20, index / 20) * 96.0, Vector2(96.0, 96.0))
	return atlas


static func reload() -> void:
	_parts.clear()
	_catalog.clear()


## Converts a part from a source and stores it in the project.
static func import_part(source: BFLDrawSource, file_name: String) -> BFPart:
	var part: BFPart = BFPartBuilder.new([source] as Array[BFLDrawSource]).build(file_name)
	if part == null or not part.id.is_valid_filename():
		return null
	DirAccess.make_dir_recursive_absolute(IMPORTED)
	if ResourceSaver.save(part, IMPORTED + part.id + ".res", ResourceSaver.FLAG_COMPRESS) != OK:
		return null
	reload()
	return part
