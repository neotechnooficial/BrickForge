@tool
class_name BFLayoutPage
extends BFWidgetPage
## The HUD during the game, one layout per situation.


func _ready() -> void:
	_suggest.extra[&"context"] = func() -> PackedStringArray: return PackedStringArray(BFDefaultLayouts.CONTEXTS)
	setup_widgets(&"hud_layouts", "layout")


func _make_new() -> Resource:
	return BFDefaultLayouts.make_hud(&"normal")


func _show_canvas() -> void:
	var layout: BFHudLayout = item as BFHudLayout
	canvas.margin = layout.margin
	canvas.widget_scale = layout.scale
	super()
	_status.text = "Shown in the situation '%s'. Drag to move, drag the white corner to resize, arrow keys for small steps." % layout.context
