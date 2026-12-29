@tool
class_name BFPanelWidget
extends BFWidget
## Box that can contain other widgets.

@export var color: Color = Color(0.09, 0.12, 0.2, 0.88)
@export var texture: Texture2D
@export var is_transparent: bool = false


func _build() -> void:
	for child_data: BFWidgetData in data.children:
		var child: BFWidget = BFWidget.create(child_data, player_index, look)
		if child != null:
			add_child(child)


func place(parent_size: Vector2) -> void:
	super(parent_size)
	for child: Node in get_children():
		if child is BFWidget:
			(child as BFWidget).place(size)
	queue_redraw()


func _draw() -> void:
	if texture != null:
		draw_texture_rect(texture, Rect2(Vector2.ZERO, size), false)
	elif not is_transparent:
		draw_style_box(look.make_panel(color), Rect2(Vector2.ZERO, size))
