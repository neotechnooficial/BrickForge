@tool
class_name BFMiniGame
extends Control
## Base class of mini-games. Draw in [method _draw], read [member player] in [method _tick] and call [method finish].
## Register it: api.registry.register(&"minigames", &"me.game", MyGame)

signal finished(success: bool)

const SIZE: Vector2 = Vector2(420.0, 320.0)

var player: BFPlayer
var character: BFCharacter
var options: Dictionary = {}
var difficulty: int = 1
var random: RandomNumberGenerator = RandomNumberGenerator.new()
var is_done: bool = false

var _last_direction: Vector2i = Vector2i.ZERO


func _init() -> void:
	size = SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Prepare the puzzle here.
func _begin() -> void:
	pass


func _tick(_delta: float) -> void:
	pass


## Solves the puzzle by itself. Used by tests and by the extra "auto hack".
func solve() -> void:
	finish(true)


func finish(success: bool) -> void:
	if not is_done:
		is_done = true
		finished.emit(success)


func _process(delta: float) -> void:
	if not is_done:
		_tick(delta)
		queue_redraw()


func pressed(action: StringName) -> bool:
	return player != null and player.is_just_pressed(action)


## One step per push of the stick: (-1, 0), (0, 1) and so on.
func read_step() -> Vector2i:
	if player == null:
		return Vector2i.ZERO
	var stick: Vector2 = player.get_move_vector()
	var direction: Vector2i = Vector2i.ZERO
	if stick.length() > 0.5:
		direction = Vector2i(signi(int(stick.x * 10.0)), 0) if absf(stick.x) > absf(stick.y) else Vector2i(0, signi(int(stick.y * 10.0)))
	if direction == _last_direction:
		return Vector2i.ZERO
	_last_direction = direction
	return direction


func draw_frame(title: String) -> void:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = Color(0.05, 0.08, 0.14, 0.94)
	box.set_corner_radius_all(16)
	box.set_border_width_all(4)
	box.border_color = Color(0.3, 0.75, 1.0)
	draw_style_box(box, Rect2(Vector2.ZERO, size))
	draw_text(title, Vector2(size.x * 0.5, 34.0), 22)


func draw_text(text: String, center: Vector2, font_size: int, color: Color = Color.WHITE) -> void:
	var font: Font = get_theme_default_font()
	var width: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	draw_string(font, center + Vector2(-width * 0.5, font_size * 0.35), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
