@tool
class_name BFHud
extends CanvasLayer
## Shows the HUD layouts of all players.

## Size of the design space. Bigger windows show the same layout, scaled.
const DESIGN_SIZE: Vector2 = Vector2(1152.0, 648.0)

static var message: String = ""
## What is being said: {"text", "speaker"}. Empty when nobody speaks.
static var subtitle: Dictionary = {}
static var _message_ends: int = 0

var look: BFHudTheme

var _areas: Dictionary[int, Control] = {}
var _layouts: Dictionary[int, BFHudLayout] = {}


static func show_message(text: String, seconds: float = 3.0) -> void:
	message = text
	_message_ends = Time.get_ticks_msec() + int(seconds * 1000.0)


func _ready() -> void:
	layer = 10
	look = find_theme()
	BF.api.events.subscribe(&"player_joined", _on_players_changed)
	BF.api.events.subscribe(&"player_left", _on_players_changed)
	rebuild()


static func find_theme() -> BFHudTheme:
	var chosen: BFHudTheme = BF.api.content.get_item(&"hud_themes", BF.api.config.hud_theme) as BFHudTheme
	if chosen != null:
		return chosen
	for item: StringName in BF.api.content.get_ids(&"hud_themes"):
		if not BF.api.content.get_item(&"hud_themes", item).resource_path.is_empty():
			return BF.api.content.get_item(&"hud_themes", item) as BFHudTheme
	return BFHudTheme.new()


## The layout for a situation. Layouts of the project come before built-in ones. Null when there is none.
static func find_layout(context: StringName) -> BFHudLayout:
	var result: BFHudLayout = null
	for item: StringName in BF.api.content.get_ids(&"hud_layouts"):
		var layout: BFHudLayout = BF.api.content.get_item(&"hud_layouts", item) as BFHudLayout
		if layout != null and layout.context == context and (result == null or not layout.resource_path.is_empty()):
			result = layout
	return result


## The situation of a player: "normal", "vehicle", "boss", "hub" or "mini_game".
static func get_context(player_index: int) -> StringName:
	if BF.api.hud.context != &"normal":
		return BF.api.hud.context
	var player: BFPlayer = BF.api.players.get_player(player_index)
	var character: BFCharacter = player.active_character as BFCharacter if player != null and is_instance_valid(player.active_character) else null
	if character != null and BFMiniGameHost.is_playing(character):
		return &"mini_game"
	if BFBinding.check("boss.active", player_index):
		return &"boss"
	if character != null and is_instance_valid(character.riding) and character.riding is BFVehicle:
		return &"vehicle"
	return &"hub" if BF.api.flow.state == BFFlowService.State.HUB else &"normal"


func _on_players_changed(_event: BFEvent) -> void:
	rebuild()


func rebuild() -> void:
	for area: Control in _areas.values():
		area.queue_free()
	_areas.clear()
	_layouts.clear()
	_update_layouts()
	_arrange()


func _update_layouts() -> void:
	for player: BFPlayer in BF.api.players.get_players():
		var layout: BFHudLayout = find_layout(get_context(player.index))
		if layout == null:
			layout = find_layout(&"normal")
		if _layouts.get(player.index) == layout:
			continue
		if _areas.has(player.index):
			_areas[player.index].queue_free()
		_layouts[player.index] = layout
		_areas[player.index] = _make_area(layout, player.index)


func _make_area(layout: BFHudLayout, player_index: int) -> Control:
	var area: Control = Control.new()
	area.mouse_filter = Control.MOUSE_FILTER_IGNORE
	area.theme = look.make_theme()
	add_child(area)
	var shown: Array[BFWidgetData] = layout.widgets + BF.api.hud.get_extra_widgets(layout)
	# Layouts made before 1.6 do not have it, and boss fights can happen in vehicles.
	if layout.context != &"mini_game" and not shown.any(func(other: BFWidgetData) -> bool: return other.properties.get(&"action", &"") == &"leave_vehicle"):
		shown.append(BFDefaultLayouts.make_leave_prompt())
	for widget_data: BFWidgetData in shown:
		var widget: BFWidget = BFWidget.create(widget_data, player_index, look)
		if widget != null:
			area.add_child(widget)
	return area


func _process(_delta: float) -> void:
	if Time.get_ticks_msec() > _message_ends:
		message = ""
	_update_layouts()
	_arrange()


## Every player gets the part of the window that shows their view.
func _arrange() -> void:
	var window: Vector2 = get_viewport().get_visible_rect().size
	for index: int in _areas:
		var part: Rect2 = BF.api.camera.get_view_rect(index)
		var area: Control = _areas[index]
		var pixels: Rect2 = Rect2(part.position * window, part.size * window)
		var factor: float = window.y / DESIGN_SIZE.y
		factor *= _layouts[index].scale * float(BFOptions.get_default().get_value("hud_scale"))
		var margin: Vector2 = Vector2.ONE * _layouts[index].margin
		area.scale = Vector2.ONE * factor
		area.position = pixels.position + margin * factor
		area.size = pixels.size / factor - margin * 2.0
		var is_shared: bool = part.size == Vector2.ONE and index > 0
		for child: Node in area.get_children():
			var widget: BFWidget = child
			widget.place(area.size)
			if is_shared:
				_mirror(widget, area.size, index)


## Players without their own view use the other side of the screen.
func _mirror(widget: BFWidget, area_size: Vector2, index: int) -> void:
	var column: int = widget.data.anchor % 3
	if widget.data.anchor in [BFWidgetData.Anchor.FULL] or column == 1:
		widget.modulate.a = 0.0
		return
	if index % 2 == 1:
		widget.position.x = area_size.x - widget.position.x - widget.size.x
	if index >= 2:
		widget.position.y = area_size.y - widget.position.y - widget.size.y
