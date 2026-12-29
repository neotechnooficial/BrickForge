@tool
class_name BFCollectibleCounterWidget
extends BFWidget
## Shows how many collectibles of a type were found.

@export var collectible: StringName = &"core.minikit"
@export var icon: Texture2D
@export var show_total: bool = true
@export_range(6, 120) var font_size: int = 24

var value: int = 0
var _label: Label = Label.new()


func _build() -> void:
	_label.add_theme_font_size_override(&"font_size", font_size)
	add_child(_label)


func _refresh(_delta: float) -> void:
	var path: String = "collectibles[%s]" % collectible
	var count: Variant = BFBinding.read(path + ".count", player_index)
	value = count if count != null else 0
	_label.text = "%d/%s" % [value, BFBinding.format(BFBinding.read(path + ".total", player_index), "")] if show_total else str(value)
	_label.position = Vector2(size.y + 6.0, 0.0)
	_label.size.y = size.y
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	queue_redraw()


func _draw() -> void:
	var texture: Texture2D = icon
	if texture == null:
		texture = BFBinding.read("collectibles[%s].icon" % collectible, player_index) as Texture2D
	if texture != null:
		draw_texture_rect(texture, Rect2(Vector2.ZERO, Vector2.ONE * size.y), false)
		return
	var tint: Variant = BFBinding.read("collectibles[%s].color" % collectible, player_index)
	var box: Rect2 = Rect2(Vector2(size.y * 0.18, size.y * 0.1), Vector2(size.y * 0.64, size.y * 0.8))
	draw_rect(box.grow(2.0), Color(0.05, 0.05, 0.08, 0.9))
	draw_rect(box, tint if tint is Color else Color.WHITE)
	draw_rect(Rect2(box.position, Vector2(box.size.x, box.size.y * 0.2)), Color("9aa2ae"))
