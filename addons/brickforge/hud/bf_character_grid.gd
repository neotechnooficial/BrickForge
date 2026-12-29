@tool
class_name BFCharacterGrid
extends Control
## The character screen of Free Play: round icons of all characters, and the selected one large above them.
## A short press of the button keeps it open: accept with jump or a click. Holding it also works: release to play.
## A padlock can be bought now, a dark shape cannot be had yet, a crossed out one is played by somebody else.

const FIRST_WAIT: float = 0.28
const NEXT_WAIT: float = 0.1
## A shorter press keeps the screen open.
const TAP_SECONDS: float = 0.3
const MOST_LINES: int = 5
const SHAPE: Color = Color(0.09, 0.09, 0.1)
const TOO_EXPENSIVE: Color = Color("ff7a6b")
const AFFORDABLE: Color = Color("8be36b")
const TAKEN: Color = Color("c8454a")

var player: BFPlayer
var action: StringName = &"character_wheel"
## One for every character: {"id", "name", "icon", "border", "abilities": [[name, description], ...], "is_unlocked", "is_for_sale", "is_taken", "unlock_text", "price", "can_pay"}.
var entries: Array[Dictionary] = []
var selected: int = 0
## Called with the id when the player chooses an unlocked character.
var chosen: Callable
var look: BFHudTheme = BFHudTheme.new()

var _wait: float = 0.0
var _is_moving: bool = false
var _has_moved: bool = false
var _held_for: float = 0.0
## The button was released, the screen stays open.
var _is_open: bool = false
var _was_clicked: bool = true
var _first_row: int = 0
var _mouse: Vector2 = Vector2.INF
var _studs: Dictionary[StringName, Color] = {}
# The layout. All lengths follow a picture of 1920 x 1080.
var _unit: float = 1.0
var _top: float = 0.0
var _cell: float = 100.0
var _columns: int = 1
var _rows: int = 1
var _shown_rows: int = 1


## Fills the screen with all characters that players can own, sorted by group.
func show_characters(current: StringName) -> void:
	entries = make_entries(look, player)
	for index: int in entries.size():
		if entries[index]["id"] == current:
			selected = index
	for kind: Array in (BF.service(&"economy") as BFEconomy).stud_kinds:
		_studs[kind[0]] = kind[2]


static func make_entries(theme_data: BFHudTheme, for_player: BFPlayer = null) -> Array[Dictionary]:
	var progress: BFProgress = BF.service(&"progress") as BFProgress
	var groups: Dictionary[String, Array] = {}
	var taken: Array[StringName] = []
	for other: BFPlayer in BF.api.players.get_players():
		if other != for_player and is_instance_valid(other.active_character) and other.active_character is BFCharacter:
			taken.append((other.active_character as BFCharacter).def.id)
	for id: StringName in BFProgress.list_ids(&"characters"):
		var def: BFCharacterDef = BF.api.content.get_item(&"characters", id) as BFCharacterDef
		var abilities: Array[PackedStringArray] = []
		for tag: StringName in def.get_all_tags():
			var data: BFAbilityTag = BF.api.content.get_item(&"ability_tags", tag) as BFAbilityTag
			abilities.append(PackedStringArray([TranslationServer.translate(data.display_name), TranslationServer.translate(data.description)] if data != null else [String(tag), ""]))
		var is_unlocked: bool = progress.is_character_unlocked(id)
		var has_price: bool = not is_unlocked and def.unlock != null and def.unlock.kind in [BFUnlockRule.Kind.BUY, BFUnlockRule.Kind.TOKEN]
		var price: int = def.unlock.price if has_price else 0
		(groups.get_or_add(def.group, []) as Array).append({
			"id": id, "name": TranslationServer.translate(def.display_name), "icon": BFPortraits.get_character(def),
			"border": BFPortraits.get_border(def, theme_data), "abilities": abilities, "is_unlocked": is_unlocked,
			"is_for_sale": progress.is_for_sale(&"characters", id), "is_taken": id in taken,
			"unlock_text": "" if is_unlocked else progress.get_unlock_text(&"characters", id), "price": price, "can_pay": progress.get_studs() >= price,
		})
	var result: Array[Dictionary] = []
	var names_of_groups: Array[String] = groups.keys()
	names_of_groups.sort()
	for group: String in names_of_groups:
		result.append_array(groups[group])
	return result


# --- Input -------------------------------------------------------------------------------------

## True while a button is down that can close the screen.
static func is_button_held(of_player: BFPlayer) -> bool:
	return of_player.is_pressed(&"jump") or of_player.is_pressed(&"special") or (of_player.device == BFPlayer.KEYBOARD and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT))


func _process(delta: float) -> void:
	var character: BFCharacter = player.active_character as BFCharacter if is_instance_valid(player.active_character) else null
	if BFLevel.current == null or character == null or not character.is_alive() or BF.api.players.get_player(player.index) != player:
		_close()
		return
	_read_stick(player.get_move_vector(), delta)
	var is_clicked: bool = false
	if player.device == BFPlayer.KEYBOARD:
		_read_mouse(get_local_mouse_position())
		var is_down: bool = Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
		is_clicked = is_down and not _was_clicked and get_index_at(get_local_mouse_position()) >= 0
		_was_clicked = is_down
		if is_clicked:
			select(get_index_at(get_local_mouse_position()))
	queue_redraw()
	if is_clicked or player.is_just_pressed(&"jump"):
		accept()
	elif player.is_just_pressed(&"special") or (_is_open and player.is_just_pressed(action)):
		_close()
	elif not _is_open and not player.is_pressed(action):
		if _held_for < TAP_SECONDS and not _has_moved:
			_is_open = true
		elif not accept():
			_close()
	_held_for += delta


## The pause button closes the screen and does not open the pause menu.
func _input(event: InputEvent) -> void:
	if player != null and event.is_action_pressed(BFInputBindings.action_name(player.index, &"start")):
		get_viewport().set_input_as_handled()
		_close()


## Plays the selected character. False when that is not possible; then the screen stays.
func accept() -> bool:
	if selected >= entries.size() or not entries[selected]["is_unlocked"] or entries[selected]["is_taken"]:
		BFAudio.get_default().play(&"denied")
		return false
	BFAudio.get_default().play(look.accept_sound)
	chosen.call(entries[selected]["id"])
	_close()
	return true


func _close() -> void:
	set_process(false)
	set_process_input(false)
	queue_free()


func _read_stick(stick: Vector2, delta: float) -> void:
	_wait -= delta
	if stick.length() < 0.4:
		_wait = 0.0
		_is_moving = false
	elif _wait <= 0.0:
		_wait = NEXT_WAIT if _is_moving else FIRST_WAIT
		_is_moving = true
		if absf(stick.x) > absf(stick.y):
			move(Vector2i(signi(roundi(stick.x)), 0))
		else:
			move(Vector2i(0, signi(roundi(stick.y))))


## Left and right continue in the next row. Up and down go to the closest icon.
func move(step: Vector2i) -> void:
	if entries.is_empty():
		return
	_update_layout()
	if step.y == 0:
		select(posmod(selected + step.x, entries.size()))
		return
	@warning_ignore("integer_division")
	var row: int = selected / _columns
	var target: int = row + step.y
	if target < 0 or target >= _rows:
		return
	var place: float = selected % _columns - (_count_in_row(row) - 1) * 0.5
	select(target * _columns + clampi(roundi(place + (_count_in_row(target) - 1) * 0.5), 0, _count_in_row(target) - 1))


func select(index: int) -> void:
	if index != selected:
		selected = index
		_has_moved = true
		BFAudio.get_default().play(look.move_sound)


## The mouse only takes over when it moves.
func _read_mouse(place: Vector2) -> void:
	var has_moved: bool = _mouse.is_finite() and place.distance_to(_mouse) > 1.0
	if has_moved or not _mouse.is_finite():
		_mouse = place
	if has_moved:
		var index: int = get_index_at(place)
		if index >= 0:
			select(index)


# --- Places ------------------------------------------------------------------------------------

## Few characters get large icons, many get small ones. After that the rows scroll.
func _update_layout() -> void:
	_unit = minf(size.x / 1100.0, size.y / 1080.0)
	_top = (size.y - 1080.0 * _unit) * 0.5
	var count: int = maxi(entries.size(), 1)
	var width: float = minf(1600.0 * _unit, size.x - 60.0 * _unit)
	var height: float = 620.0 * _unit
	for extent: int in range(140, 59, -4):
		_cell = extent * _unit
		_columns = maxi(floori(width / _cell), 1)
		_rows = ceili(count / float(_columns))
		if _rows * _cell <= height:
			break
	if _rows <= 4:
		# Rows of the same length look better than one icon alone.
		_columns = ceili(count / float(_rows))
	_shown_rows = clampi(floori(height / _cell), 1, _rows)
	@warning_ignore("integer_division")
	var row: int = selected / _columns
	var margin: int = 1 if _shown_rows > 2 else 0
	_first_row = clampi(_first_row, row - _shown_rows + 1 + margin, row - margin)
	_first_row = clampi(_first_row, 0, _rows - _shown_rows)


func _count_in_row(row: int) -> int:
	return mini(_columns, entries.size() - row * _columns)


## The square of an icon. Every row is centered. Empty when the row is scrolled away.
func get_cell_rect(index: int) -> Rect2:
	@warning_ignore("integer_division")
	var row: int = index / _columns
	if row < _first_row or row >= _first_row + _shown_rows:
		return Rect2()
	var left: float = (size.x - _count_in_row(row) * _cell) * 0.5
	var first: float = _top + 340.0 * _unit + (620.0 * _unit - _shown_rows * _cell) * 0.35
	return Rect2(Vector2(left + index % _columns * _cell, first + (row - _first_row) * _cell), Vector2.ONE * _cell)


func get_index_at(place: Vector2) -> int:
	_update_layout()
	for index: int in entries.size():
		if get_cell_rect(index).has_point(place):
			return index
	return -1


# --- Drawing -----------------------------------------------------------------------------------

func _draw() -> void:
	if entries.is_empty() or player == null:
		return
	_update_layout()
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.0, 0.0, 0.0, 0.9))
	_draw_studs()
	_draw_selected()
	for index: int in entries.size():
		if index != selected and get_cell_rect(index).has_area():
			_draw_entry(entries[index], get_cell_rect(index).get_center(), _cell * 0.45, entries[index]["border"] as Color)
	_draw_ring(entries[selected], get_cell_rect(selected).get_center(), _cell * 0.64)
	_draw_arrows()
	_draw_prompts()


func _draw_studs() -> void:
	var amount: String = BFBinding.group_digits((BF.service(&"progress") as BFProgress).get_studs())
	var gold: Color = _studs.get(&"gold", look.accent)
	var middle: Vector2 = Vector2(size.x * 0.5, _top + 62.0 * _unit)
	var half: float = _measure(amount, 56) * 0.5
	_text(Rect2(middle.x - half, middle.y - 35.0 * _unit, half * 2.0 + 2.0, 70.0 * _unit), amount, 56, gold)
	_draw_stud(middle - Vector2(half + 52.0 * _unit, 0.0), 72.0 * _unit, gold, false)
	_draw_stud(middle + Vector2(half + 52.0 * _unit, 0.0), 72.0 * _unit, _studs.get(&"silver", Color("b9c0ca")) as Color, true)


func _draw_stud(center: Vector2, extent: float, color: Color, from_side: bool) -> void:
	draw_texture_rect(get_stud_picture(color, from_side), Rect2(center - Vector2.ONE * extent * 0.5, Vector2.ONE * extent), false)


## The real stud, seen from the front or almost from the side.
static func get_stud_picture(color: Color, from_side: bool) -> Texture2D:
	var build: Callable = func() -> Node3D:
		var root: Node3D = Node3D.new()
		# The light of pictures is bright. A darker color keeps the edges visible.
		var stud: MeshInstance3D = BFShape.mesh(BFStudKind.get_mesh(), color.darkened(0.25))
		stud.rotation = Vector3(PI * 0.5, 0.0, 0.0)
		root.add_child(stud)
		return root
	var direction: Vector3 = Vector3(1.0, 0.2, 0.5) if from_side else Vector3(-0.45, 0.35, 1.0)
	return BFPortraits.get_picture("stud:%s:%s" % [color.to_html(), from_side], build, AABB(Vector3.ONE * -0.17, Vector3.ONE * 0.34), direction)


func _draw_selected() -> void:
	var entry: Dictionary = entries[selected]
	var middle: Vector2 = Vector2(size.x * 0.5, _top + 196.0 * _unit)
	_draw_ring(entry, middle, 72.0 * _unit, true)
	_text(Rect2(20.0 * _unit, _top + 272.0 * _unit, size.x - 40.0 * _unit, 58.0 * _unit), str(entry["name"]), 46, look.text_color, true, true)
	var left: float = middle.x + 124.0 * _unit
	var width: float = minf(size.x - left - 20.0 * _unit, 660.0 * _unit)
	var line: Rect2 = Rect2(left, _top + 144.0 * _unit, width, 32.0 * _unit)
	if entry["is_taken"]:
		_text(line, "*" + tr("Another player is using this character"), 25, TOO_EXPENSIVE)
		return
	if not entry["is_unlocked"]:
		_text(line, "*" + str(entry["unlock_text"]), 25, look.text_color)
		if entry["price"] > 0:
			_draw_stud(Vector2(left + 24.0 * _unit, line.position.y + 66.0 * _unit), 48.0 * _unit, _studs.get(&"gold", look.accent) as Color, false)
			_text(Rect2(left + 56.0 * _unit, line.position.y + 44.0 * _unit, width - 56.0 * _unit, 44.0 * _unit), BFBinding.group_digits(entry["price"] as int), 38, AFFORDABLE if entry["can_pay"] else TOO_EXPENSIVE)
		return
	var abilities: Array[PackedStringArray] = entry["abilities"]
	# Up to three lines stay beside the middle of the icon.
	line.position.y -= maxf(minf(abilities.size(), MOST_LINES) - 3.0, 0.0) * 18.0 * _unit
	for index: int in mini(abilities.size(), MOST_LINES):
		if index == MOST_LINES - 1 and abilities.size() > MOST_LINES:
			var others: PackedStringArray = PackedStringArray()
			for ability: PackedStringArray in abilities.slice(index):
				others.append(ability[0])
			_text(line, "*" + ", ".join(others), 25, look.accent)
			return
		var title: String = "*" + abilities[index][0]
		_text(line, title, 25, look.accent)
		var used: float = _measure(title + "  ", 25)
		if width - used > 80.0 * _unit:
			_text(Rect2(line.position + Vector2(used, 0.0), Vector2(width - used, line.size.y)), abilities[index][1], 25, look.text_color)
		line.position.y += 36.0 * _unit


## The selected icon: larger, always in full color when shown on top, with the colored ring.
func _draw_ring(entry: Dictionary, center: Vector2, radius: float, in_color: bool = false) -> void:
	if in_color:
		BFPortraits.draw_badge(self, entry["icon"] as Texture2D, center, radius * 0.94, Color.BLACK, Color.TRANSPARENT)
	else:
		_draw_entry(entry, center, radius * 0.94, Color.TRANSPARENT)
	var color: Color = look.icon_selected_color
	draw_arc(center, radius * 0.95, 0.0, TAU, 64, color, radius * 0.07, true)
	for part: int in 4:
		draw_arc(center, radius * 1.01, TAU * part / 4.0 + 0.14, TAU * (part + 1) / 4.0 - 0.14, 20, color.lightened(0.25), radius * 0.06, true)


func _draw_entry(entry: Dictionary, center: Vector2, radius: float, border: Color) -> void:
	if entry["is_for_sale"]:
		BFPortraits.draw_badge(self, null, center, radius, Color(0.02, 0.02, 0.03), border)
		_draw_lock(center, radius)
		return
	BFPortraits.draw_badge(self, entry["icon"] as Texture2D, center, radius, Color(0.02, 0.02, 0.03), TAKEN if entry["is_taken"] else border, Color.WHITE if entry["is_unlocked"] else SHAPE)
	if entry["is_taken"]:
		var edge: Vector2 = Vector2.from_angle(PI * 0.25) * radius * 0.92
		draw_line(center - edge, center + edge, TAKEN, radius * 0.1, true)


func _draw_lock(center: Vector2, radius: float) -> void:
	var body: Rect2 = Rect2(center + Vector2(-0.34, -0.08) * radius, Vector2(0.68, 0.6) * radius)
	draw_arc(center + Vector2(0.0, -0.18) * radius, radius * 0.24, PI, TAU, 16, Color.WHITE, radius * 0.13, true)
	for side: float in [-0.24, 0.24]:
		draw_line(center + Vector2(side, -0.19) * radius, center + Vector2(side, 0.0) * radius, Color.WHITE, radius * 0.13)
	draw_rect(body, Color.WHITE)
	draw_circle(body.get_center() - Vector2(0.0, 0.07) * radius, radius * 0.1, Color.BLACK)
	draw_line(body.get_center(), body.get_center() + Vector2(0.0, 0.17) * radius, Color.BLACK, radius * 0.09)


func _draw_arrows() -> void:
	for direction: int in [-1, 1] as Array[int]:
		if (_first_row > 0) if direction < 0 else (_first_row + _shown_rows < _rows):
			var middle: Vector2 = Vector2(size.x * 0.5, _top + (338.0 if direction < 0 else 966.0) * _unit)
			var wide: Vector2 = Vector2(16.0 * _unit, 0.0)
			draw_colored_polygon([middle - wide, middle + wide, middle + Vector2(0.0, 12.0 * direction * _unit)], look.icon_selected_color)


func _draw_prompts() -> void:
	var height: float = maxf(38.0 * _unit, 14.0)
	var letters: int = maxi(roundi(32.0 * _unit), 9)
	var line: float = _top + 1008.0 * _unit
	var side: float = size.x * 0.06
	var cancel: StringName = &"start" if player.device == BFPlayer.KEYBOARD else &"special"
	BFPromptWidget.draw_prompt(self, Vector2(side, line), height, cancel, player.device, tr("Cancel"), _get_font(), letters)
	var width: float = BFPromptWidget.get_prompt_width(height, &"jump", player.device, tr("Accept"), _get_font(), letters)
	BFPromptWidget.draw_prompt(self, Vector2(size.x - side - width, line), height, &"jump", player.device, tr("Accept"), _get_font(), letters)


func _get_font(is_title: bool = false) -> Font:
	if is_title and look.title_font != null:
		return look.title_font
	return look.font if look.font != null else ThemeDB.fallback_font


func _get_letters(points: int) -> int:
	return maxi(roundi(points * _unit), 9)


func _measure(text: String, points: int) -> float:
	return _get_font().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, _get_letters(points)).x


## One line in the middle of the height. Long texts get smaller letters.
func _text(area: Rect2, text: String, points: int, color: Color, is_title: bool = false, is_centered: bool = false) -> void:
	var font: Font = _get_font(is_title)
	var letters: int = _get_letters(points)
	while letters > 9 and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, letters).x > area.size.x:
		letters -= 1
	var alignment: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER if is_centered else HORIZONTAL_ALIGNMENT_LEFT
	var base: Vector2 = Vector2(area.position.x, area.get_center().y + (font.get_ascent(letters) - font.get_descent(letters)) * 0.5)
	draw_string_outline(font, base, text, alignment, area.size.x, letters, 4, Color(0.0, 0.0, 0.0, 0.8))
	draw_string(font, base, text, alignment, area.size.x, letters, color)
