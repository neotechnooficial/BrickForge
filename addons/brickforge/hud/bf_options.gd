@tool
class_name BFOptions
extends RefCounted
## Video, sound, language and controls chosen by the player. Service "options".
## Stored for all saves in user://options.json. Only known names with the right type are read.

const MAX_FILE_BYTES: int = 65536
const MAX_ACTIONS: int = 200
## Name -> default. The type of the default is the type of the option.
const DEFAULTS: Dictionary[String, Variant] = {
	"fullscreen": false, "vsync": true, "render_scale": 1.0, "shadows": "high", "antialiasing": true,
	"volume": 1.0, "music": 0.8, "effects": 1.0, "voices": 1.0,
	"language": "en", "subtitles": true, "camera_shake": 1.0, "hud_scale": 1.0,
}
const RANGES: Dictionary[String, Vector2] = {
	"render_scale": Vector2(0.5, 1.0), "volume": Vector2(0.0, 1.0), "music": Vector2(0.0, 1.0), "effects": Vector2(0.0, 1.0),
	"voices": Vector2(0.0, 1.0), "camera_shake": Vector2(0.0, 1.0), "hud_scale": Vector2(0.7, 1.3),
}
## Plain arrays: a constant with PackedStringArray values crashes Godot 4.8.
const CHOICES: Dictionary[String, Array] = {"shadows": ["off", "low", "high"]}
const BUSES: Dictionary[String, StringName] = {"volume": &"Master", "music": &"Music", "effects": &"Effects", "voices": &"Voices"}

var path: String = "user://options.json"
var values: Dictionary[String, Variant] = DEFAULTS.duplicate()


static func get_default() -> BFOptions:
	return BF.service(&"options") as BFOptions


func get_value(name: String) -> Variant:
	return values.get(name)


## Checks, applies and stores a value.
func set_value(name: String, value: Variant) -> void:
	if not DEFAULTS.has(name):
		return
	values[name] = _clean(name, value)
	apply(name)
	save()


static func _clean(name: String, value: Variant) -> Variant:
	var fallback: Variant = DEFAULTS[name]
	if fallback is bool:
		return value if value is bool else str(value) == "true"
	if fallback is float:
		return clampf(str(value).to_float(), RANGES[name].x, RANGES[name].y)
	if CHOICES.has(name):
		return str(value) if str(value) in CHOICES[name] else fallback
	return str(value).left(16)


func get_choices(name: String) -> PackedStringArray:
	if name == "language":
		var languages: PackedStringArray = PackedStringArray(["en"])
		for locale: String in TranslationServer.get_loaded_locales():
			if locale not in languages:
				languages.append(locale)
		return languages
	return PackedStringArray(CHOICES.get(name, []) as Array)


static func get_choice_name(name: String, choice: String) -> String:
	return TranslationServer.get_locale_name(choice) if name == "language" else choice.capitalize()


func apply_all() -> void:
	for name: String in DEFAULTS:
		apply(name)


func apply(name: String) -> void:
	if Engine.is_editor_hint():
		return
	var window: Window = (Engine.get_main_loop() as SceneTree).root
	match name:
		"fullscreen":
			if DisplayServer.get_name() != "headless" and not window.is_embedded():
				var wanted: Window.Mode = Window.MODE_FULLSCREEN if values[name] else Window.MODE_WINDOWED
				if window.mode != wanted and (values[name] or window.mode == Window.MODE_FULLSCREEN):
					window.mode = wanted
		"vsync":
			DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if values[name] else DisplayServer.VSYNC_DISABLED)
		"render_scale":
			window.scaling_3d_scale = values[name]
		"antialiasing":
			window.msaa_3d = Viewport.MSAA_4X if values[name] else Viewport.MSAA_DISABLED
		"shadows":
			var size: int = {"off": 0, "low": 2048, "high": 4096}[values[name]]
			RenderingServer.directional_shadow_atlas_set_size(maxi(size, 256), true)
			RenderingServer.directional_soft_shadow_filter_set_quality(
				RenderingServer.SHADOW_QUALITY_SOFT_LOW if size > 2048 else RenderingServer.SHADOW_QUALITY_HARD)
			BFLighting.has_shadows = size > 0
			window.get_tree().call_group(&"bf_sun", &"set_shadow", size > 0)
		"volume", "music", "effects", "voices":
			var bus: int = AudioServer.get_bus_index(BUSES[name])
			if bus >= 0:
				AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(float(values[name]), 0.0001)))
				AudioServer.set_bus_mute(bus, float(values[name]) <= 0.001)
		"language":
			TranslationServer.set_locale(str(values[name]))
		"camera_shake":
			BF.api.camera.shake_factor = values[name]


# --- Controls ----------------------------------------------------------------------------------

## Stores a new key, mouse button or gamepad button. Returns the action that lost it, or an empty name.
func rebind(action: StringName, event: InputEvent) -> StringName:
	var pressed: Array = BFInputBindings.read_event(event)
	if pressed.is_empty():
		return &""
	var code: int = pressed[0]
	var is_pad: bool = pressed[1]
	var table: Dictionary = BFInputBindings.custom_buttons if is_pad else BFInputBindings.custom_keys
	var before: int = BFInputBindings.get_button(action) if is_pad else BFInputBindings.get_key(action)
	var loser: StringName = &""
	for other: StringName in BFInputBindings.get_actions():
		var theirs: int = BFInputBindings.get_button(other) if is_pad else BFInputBindings.get_key(other)
		if other != action and theirs == code:
			# The two actions trade places, so nothing is left without a key.
			loser = other
			table[other] = before
	table[action] = code
	BFInputBindings.refresh(BF.api.players.get_players())
	save()
	return loser


func reset_controls() -> void:
	BFInputBindings.custom_keys.clear()
	BFInputBindings.custom_buttons.clear()
	BFInputBindings.refresh(BF.api.players.get_players())
	save()


# --- File --------------------------------------------------------------------------------------

func save() -> void:
	if Engine.is_editor_hint():
		return
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		BFLog.error(&"options", "Options could not be saved: %s" % error_string(FileAccess.get_open_error()))
		return
	file.store_string(JSON.stringify({"values": values, "keys": BFInputBindings.custom_keys, "buttons": BFInputBindings.custom_buttons}, "\t"))


func load_file() -> void:
	if not FileAccess.file_exists(path):
		return
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null or file.get_length() > MAX_FILE_BYTES:
		return
	var stored: Dictionary = BFSafeData.parse_json(file.get_as_text()) as Dictionary if BFSafeData.parse_json(file.get_as_text()) is Dictionary else {}
	var found: Dictionary = stored["values"] if stored.get("values") is Dictionary else {}
	for name: String in DEFAULTS:
		if found.has(name):
			values[name] = _clean(name, found[name])
	for entry: Array in [["keys", BFInputBindings.custom_keys, BFInputBindings.is_valid_key], ["buttons", BFInputBindings.custom_buttons, BFInputBindings.is_valid_button]]:
		var table: Dictionary = stored[entry[0]] if stored.get(entry[0]) is Dictionary else {}
		# Names of switched-off modules stay in the file, so their controls are kept.
		for action: String in table.keys().slice(0, MAX_ACTIONS):
			var code: Variant = table[action]
			if (BFIds.is_plain(action) or BFIds.is_namespaced(action)) and action.length() <= 64 and code is float and bool((entry[2] as Callable).call(int(code as float))):
				(entry[1] as Dictionary)[StringName(action)] = int(code as float)
