@tool
class_name BFTravelMapWidget
extends BFWidget
## Map with buttons at the places players can travel to.

## Data path of the places, "travel.places" or "travel.worlds".
@export var items: String = "travel.places"
@export var background: Color = Color(0.13, 0.3, 0.42, 0.95)
@export var line_color: Color = Color(1.0, 1.0, 1.0, 0.35)

var value: int = 0
var _places: Array = []


func _build() -> void:
	var list: Variant = BFBinding.read(items, player_index)
	_places = list if list is Array else []
	for entry: Dictionary in _places:
		var button: Button = Button.new()
		button.text = tr(str(entry["text"]))
		button.disabled = entry.get("disabled", false)
		button.focus_mode = Control.FOCUS_NONE if button.disabled else Control.FOCUS_ALL
		button.tooltip_text = entry.get("detail", "")
		button.pressed.connect(func() -> void:
			BFMenus.get_default().play_accept_sound()
			BFMenus.get_default().run_action(str(entry["action"])))
		button.focus_entered.connect(func() -> void: BFMenus.get_default().play_move_sound())
		add_child(button)
	mouse_filter = Control.MOUSE_FILTER_PASS


func _refresh(_delta: float) -> void:
	for index: int in mini(get_child_count(), _places.size()):
		var button: Button = get_child(index) as Button
		button.position = (get_place(index) - button.size * 0.5).clamp(Vector2.ONE * 8.0, (size - button.size - Vector2.ONE * 8.0).max(Vector2.ONE * 8.0))
	queue_redraw()


func get_place(index: int) -> Vector2:
	return ((_places[index] as Dictionary).get("place", Vector2.ONE * 0.5) as Vector2) * size


func _draw() -> void:
	draw_style_box(look.make_panel(background), Rect2(Vector2.ZERO, size))
	for index: int in range(1, _places.size()):
		draw_dashed_line(get_place(index - 1), get_place(index), line_color, 3.0, 10.0)
	for index: int in _places.size():
		var tint: Color = (_places[index] as Dictionary).get("color", look.accent)
		draw_circle(get_place(index), 34.0, Color(tint, 0.5))
