@tool
class_name BFTranslations
extends RefCounted
## Texts of the game in other languages: one JSON file per language in game/translations/, original text -> translation.

const FOLDER: String = "translations"
const MAX_BYTES: int = 4 * 1024 * 1024
## Properties that players can read.
const TEXT_FIELDS: Array[StringName] = [&"display_name", &"plural_name", &"description", &"text", &"title", &"message", &"intro_line", &"speaker", &"group", &"wheel_name", &"episode", &"stud_meter_name", &"game_name"]


static func get_folder(config: BFGameConfig) -> String:
	return config.content_root.path_join(FOLDER)


## Called at the start of the game. Returns the languages that were found.
static func load_all(config: BFGameConfig) -> PackedStringArray:
	var result: PackedStringArray = PackedStringArray()
	for file_name: String in ResourceLoader.list_directory(get_folder(config)):
		if file_name.ends_with(".json"):
			var locale: String = file_name.get_basename()
			var texts: Dictionary[String, String] = load_texts(config, locale)
			var translation: Translation = Translation.new()
			translation.locale = locale
			for source: String in texts:
				if not texts[source].is_empty():
					translation.add_message(source, texts[source])
			TranslationServer.add_translation(translation)
			result.append(locale)
	return result


static func load_texts(config: BFGameConfig, locale: String) -> Dictionary[String, String]:
	var result: Dictionary[String, String] = {}
	var file: FileAccess = FileAccess.open("%s/%s.json" % [get_folder(config), locale], FileAccess.READ)
	if file == null or file.get_length() > MAX_BYTES:
		return result
	var parsed: Variant = BFSafeData.parse_json(file.get_as_text())
	if parsed is not Dictionary:
		return result
	var values: Dictionary = parsed
	for source: Variant in values:
		if source is String and values[source] is String:
			result[source] = values[source]
	return result


static func save_texts(config: BFGameConfig, locale: String, texts: Dictionary[String, String]) -> Error:
	DirAccess.make_dir_recursive_absolute(get_folder(config))
	var file: FileAccess = FileAccess.open("%s/%s.json" % [get_folder(config), locale], FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_string(JSON.stringify(texts, "\t", true))
	return OK


## Every text of the content, sorted.
static func collect(api: BFApi) -> PackedStringArray:
	var found: Dictionary[String, bool] = {}
	var seen: Dictionary[int, bool] = {}
	_collect_from(api.config, found, seen)
	for category: StringName in BFContent.FOLDERS:
		if category == &"props":
			continue
		for id: StringName in api.content.get_ids(category):
			var item: Resource = api.content.get_item(category, id)
			_collect_from(item, found, seen)
			if item is BFLevelDef:
				for path: String in (item as BFLevelDef).sections:
					if ResourceLoader.exists(path):
						_collect_from(load(path), found, seen)
	var result: PackedStringArray = PackedStringArray(found.keys())
	result.sort()
	return result


static func _collect_from(value: Variant, found: Dictionary[String, bool], seen: Dictionary[int, bool]) -> void:
	if value is Array:
		for entry: Variant in value as Array:
			if entry is Resource or entry is Array:
				_collect_from(entry, found, seen)
		return
	if value is not Resource:
		return
	var resource: Resource = value
	if resource.get_script() == null or seen.has(resource.get_instance_id()) or resource is BFBrickSet:
		return
	seen[resource.get_instance_id()] = true
	for property: Dictionary in resource.get_property_list():
		if not int(property["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE or not int(property["usage"]) & PROPERTY_USAGE_STORAGE:
			continue
		var id: StringName = property["name"]
		var inside: Variant = resource.get(id)
		if id in TEXT_FIELDS and inside is String:
			_add_text(str(inside), found)
		elif inside is Dictionary:
			for key: Variant in inside as Dictionary:
				if StringName(str(key)) in TEXT_FIELDS and (inside as Dictionary)[key] is String:
					_add_text(str((inside as Dictionary)[key]), found)
				elif (inside as Dictionary)[key] is Resource or (inside as Dictionary)[key] is Array:
					_collect_from((inside as Dictionary)[key], found, seen)
		else:
			_collect_from(inside, found, seen)


## Texts made only of data, such as "{boss.name}", need no translation.
static func _add_text(text: String, found: Dictionary[String, bool]) -> void:
	var rest: String = RegEx.create_from_string("\\{[^}]*\\}").sub(text, "", true)
	if RegEx.create_from_string("\\p{L}").search(rest) != null:
		found[text] = true


## Texts without a translation.
static func get_missing(api: BFApi, locale: String) -> PackedStringArray:
	var texts: Dictionary[String, String] = load_texts(api.config, locale)
	var result: PackedStringArray = PackedStringArray()
	for text: String in collect(api):
		if str(texts.get(text, "")).is_empty():
			result.append(text)
	return result


static func get_locales(config: BFGameConfig) -> PackedStringArray:
	var result: PackedStringArray = PackedStringArray()
	for file_name: String in ResourceLoader.list_directory(get_folder(config)):
		if file_name.ends_with(".json"):
			result.append(file_name.get_basename())
	return result
