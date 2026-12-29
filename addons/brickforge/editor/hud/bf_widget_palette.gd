@tool
class_name BFWidgetPalette
extends RefCounted
## Ready-made widgets for the "Add" menu.


## [[group, title, function that makes the data], ...]. Widgets of modules are added at the end.
static func get_entries() -> Array[Array]:
	var at: Dictionary = BFWidgetData.Anchor
	var result: Array[Array] = [
		["HUD", "Hearts", &"core.hearts", Vector2(160, 28), {}, {&"value": "player.health", &"maximum": "player.max_health"}],
		["HUD", "Health bar", &"core.bar", Vector2(200, 22), {&"color": Color("e8344a")}, {&"value": "player.health", &"maximum": "player.max_health"}],
		["HUD", "Portrait", &"core.portrait", Vector2(72, 72), {}, {&"value": "player.id", &"picture": "player.portrait", &"skin": "player.skin", &"hair": "player.hair"}],
		["HUD", "Party", &"core.party", Vector2(180, 40), {}, {}],
		["HUD", "Abilities", &"core.ability_icons", Vector2(220, 28), {}, {}],
		["HUD", "Stud counter", &"core.stud_counter", Vector2(200, 34), {}, {&"value": "level.studs"}],
		["HUD", "Stud meter", &"core.bar", Vector2(260, 18), {}, {&"value": "level.stud_meter"}],
		["HUD", "Collectible counter", &"core.collectible_counter", Vector2(110, 32), {}, {}],
		["HUD", "Objective", &"core.label", Vector2(480, 44), {&"text": "{level.objective}", &"align": "center"}, {}],
		["HUD", "Timer", &"core.label", Vector2(120, 36), {&"text": "{level.seconds|time}", &"font_size": 26}, {}],
		["HUD", "Boss health", &"core.bar", Vector2(520, 22), {&"color": Color("e8344a")}, {&"value": "boss.share", &"pips": "boss.pips"}],
		["HUD", "Map", &"core.minimap", Vector2(150, 150), {}, {}],
		["HUD", "Compass", &"core.compass", Vector2(120, 48), {}, {}],
		["HUD", "Messages", &"core.message", Vector2(760, 80), {}, {}],
		["HUD", "Subtitles", &"core.subtitle", Vector2(820, 64), {}, {}],
		["HUD", "Button hint", &"core.prompt", Vector2(180, 36), {&"text": "Jump"}, {}],
		["HUD", "Crosshair", &"core.reticle", Vector2(60, 60), {}, {}],
		["Menu", "Button", &"core.button", Vector2(320, 54), {&"text": "Button", &"action": "back"}, {}],
		["Menu", "List", &"core.list", Vector2(560, 300), {}, {}],
		["Menu", "Slider", &"core.slider", Vector2(460, 48), {&"option": "music", &"text": "Music"}, {}],
		["Menu", "Switch", &"core.toggle", Vector2(460, 48), {&"option": "fullscreen", &"text": "Full screen"}, {}],
		["Menu", "Choice", &"core.choice", Vector2(460, 48), {&"option": "language", &"text": "Language"}, {}],
		["Menu", "Controls", &"core.controls", Vector2(820, 360), {}, {}],
		["Menu", "Letter keys", &"core.keypad", Vector2(640, 230), {}, {}],
		["Menu", "Scrolling text", &"core.scroll_text", Vector2(860, 500), {}, {}],
		["General", "Text", &"core.label", Vector2(300, 40), {}, {}],
		["General", "Picture", &"core.image", Vector2(160, 160), {}, {}],
		["General", "Panel", &"core.panel", Vector2(320, 200), {}, {}],
	]
	var known: Array[StringName] = []
	for entry: Array in result:
		known.append(entry[2] as StringName)
	for id: StringName in BF.api.registry.get_ids(&"hud_widgets"):
		if id not in known:
			result.append(["Modules", String(id), id, Vector2(200, 60), {}, {}])
	var entries: Array[Array] = []
	entries.assign(result.map(func(entry: Array) -> Array: return [entry[0], entry[1], func() -> BFWidgetData:
		var data: BFWidgetData = BFWidgetData.make(entry[2] as StringName, str(entry[1]), at.CENTER, Vector2.ZERO, entry[3] as Vector2, entry[4] as Dictionary)
		data.bindings.assign(entry[5] as Dictionary)
		return data]))
	return entries
