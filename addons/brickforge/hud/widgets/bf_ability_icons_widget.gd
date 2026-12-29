@tool
class_name BFAbilityIconsWidget
extends BFWidget
## The ability tags of the current character.

@export_range(12.0, 80.0) var icon_size: float = 26.0
@export var show_names: bool = false
@export_range(1, 20) var limit: int = 8

var value: String = ""


func _refresh(_delta: float) -> void:
	var tags: Variant = BFBinding.read("player.tags", player_index)
	value = ",".join(PackedStringArray(tags as Array)) if tags is Array else ""
	queue_redraw()


func _draw() -> void:
	var place: Vector2 = Vector2.ZERO
	for id: String in value.split(",", false).slice(0, limit):
		var tag: BFAbilityTag = BF.api.registry.get_entry(&"ability_tags", StringName(id)) if BF.api.registry.has_entry(&"ability_tags", StringName(id)) else null
		if tag == null:
			continue
		var box: Rect2 = Rect2(place, Vector2.ONE * icon_size)
		if tag.icon != null:
			draw_texture_rect(tag.icon, box, false)
		else:
			draw_circle(box.get_center(), icon_size * 0.5, Color(0.05, 0.05, 0.08))
			draw_circle(box.get_center(), icon_size * 0.44, tag.color)
			draw_string(ThemeDB.fallback_font, place + Vector2(0.0, icon_size * 0.7), tag.display_name.left(1).to_upper(), HORIZONTAL_ALIGNMENT_CENTER, icon_size, int(icon_size * 0.55), Color.BLACK if tag.color.get_luminance() > 0.5 else Color.WHITE)
		if show_names:
			draw_string(ThemeDB.fallback_font, place + Vector2(icon_size + 6.0, icon_size * 0.7), tr(tag.display_name), HORIZONTAL_ALIGNMENT_LEFT, -1, int(icon_size * 0.6))
			place.y += icon_size + 4.0
		else:
			place.x += icon_size + 4.0
