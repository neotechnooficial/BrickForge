@tool
class_name BFWheels
extends CanvasLayer
## Opens the character screen of Free Play, and the wheel for tools and spells.

class Wheel:
	extends Control
	var player: BFPlayer
	var action: StringName
	var title: String
	## {"text", "color"}
	var entries: Array[Dictionary] = []
	var selected: int = 0
	var chosen: Callable

	func _process(_delta: float) -> void:
		var stick: Vector2 = player.get_move_vector()
		if stick.length() > 0.5:
			selected = posmod(roundi((stick.angle() + PI * 0.5) / TAU * entries.size()), entries.size())
		queue_redraw()
		if not player.is_pressed(action):
			chosen.call(selected)
			queue_free()

	func _draw() -> void:
		var font: Font = ThemeDB.fallback_font
		var center: Vector2 = size * 0.5
		for index: int in entries.size():
			var angle: float = TAU * index / entries.size() - PI * 0.5
			var place: Vector2 = center + Vector2.from_angle(angle) * 130.0
			draw_circle(place, 46.0, Color(1.0, 0.75, 0.2) if index == selected else Color(0.1, 0.13, 0.2, 0.9))
			draw_circle(place, 40.0, entries[index]["color"] as Color)
			draw_string_outline(font, place + Vector2(-60.0, 6.0), str(entries[index]["text"]), HORIZONTAL_ALIGNMENT_CENTER, 120.0, 15, 6, Color.BLACK)
			draw_string(font, place + Vector2(-60.0, 6.0), str(entries[index]["text"]), HORIZONTAL_ALIGNMENT_CENTER, 120.0, 15)
		draw_string_outline(font, center + Vector2(-100.0, 6.0), title, HORIZONTAL_ALIGNMENT_CENTER, 200.0, 20, 6, Color.BLACK)
		draw_string(font, center + Vector2(-100.0, 6.0), title, HORIZONTAL_ALIGNMENT_CENTER, 200.0, 20)


var _open: Dictionary[int, Control] = {}
var _grid_players: Dictionary[int, bool] = {}
var _prepared_level: BFLevel


func _ready() -> void:
	layer = 15


func _process(_delta: float) -> void:
	_prepare_pictures()
	for player: BFPlayer in BF.api.players.get_players():
		if not is_instance_valid(player.active_character):
			continue
		var character: BFCharacter = player.active_character as BFCharacter
		if is_instance_valid(_open.get(player.index)):
			continue
		# The button that closed the character screen must not make the hero jump.
		if _grid_players.has(player.index) and BFCharacterGrid.is_button_held(player):
			continue
		_grid_players.erase(player.index)
		player.is_in_menu = false
		if character == null or not character.is_alive() or character.mode == BFCharacter.Mode.LOCKED or BFMenus.get_default().is_open():
			continue
		if player.is_just_pressed(&"character_wheel") and BFLevel.current != null and BFLevel.current.is_free_play:
			_open_characters(player, character)
		elif player.is_just_pressed(&"special_alt") and character.def.wheel.size() > 1:
			_open_tools(player, character)


func _open_characters(player: BFPlayer, character: BFCharacter) -> void:
	var grid: BFCharacterGrid = BFCharacterGrid.new()
	grid.player = player
	grid.look = BFHud.find_theme()
	grid.design = BFCharacterScreenLook.get_current()
	grid.show_characters(character.def.id)
	grid.chosen = func(id: StringName) -> void:
		if BFLevel.current != null and not BFLevel.current.swap_in(player, id):
			BFAudio.get_default().play(&"denied")
	_show(grid, player)
	_grid_players[player.index] = true


## Draws the pictures before somebody needs them.
func _prepare_pictures() -> void:
	if BFLevel.current == _prepared_level:
		return
	_prepared_level = BFLevel.current
	if _prepared_level != null and _prepared_level.is_free_play:
		for kind: Array in (BF.service(&"economy") as BFEconomy).stud_kinds:
			if kind[0] in [&"gold", &"silver"]:
				BFCharacterGrid.get_stud_picture(kind[2] as Color, kind[0] == &"silver")
		for id: StringName in BFProgress.list_ids(&"characters"):
			BFPortraits.get_character(BF.api.content.get_item(&"characters", id) as BFCharacterDef)


func _open_tools(player: BFPlayer, character: BFCharacter) -> void:
	var wheel: Wheel = _make(player, &"special_alt", tr(character.def.wheel_name))
	for ability: BFAbility in character.def.wheel:
		var tag: BFAbilityTag = BF.api.content.get_item(&"ability_tags", ability.grants_tags[0]) as BFAbilityTag if not ability.grants_tags.is_empty() else null
		wheel.entries.append({"text": tr(ability.display_name), "color": tag.color if tag != null else Color.GRAY})
	wheel.selected = character.wheel_index
	wheel.chosen = func(index: int) -> void:
		if is_instance_valid(character):
			character.select_wheel(index)


func _make(player: BFPlayer, action: StringName, title: String) -> Wheel:
	var wheel: Wheel = Wheel.new()
	wheel.player = player
	wheel.action = action
	wheel.title = title
	_show(wheel, player)
	return wheel


## Fills the part of the screen that belongs to the player.
func _show(control: Control, player: BFPlayer) -> void:
	control.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var window: Vector2 = get_viewport().get_visible_rect().size
	var part: Rect2 = BF.api.camera.get_view_rect(player.index)
	control.position = part.position * window
	control.size = part.size * window
	add_child(control)
	_open[player.index] = control
	player.is_in_menu = true
