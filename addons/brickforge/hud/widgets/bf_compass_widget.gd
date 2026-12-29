@tool
class_name BFCompassWidget
extends BFWidget
## Arrow and distance to the objective.

@export var color: Color = Color("ffd23c")
@export var show_distance: bool = true
@export_range(6, 60) var font_size: int = 16

## Meters to the objective, -1 without one.
var value: int = -1
var _angle: float = 0.0


func _refresh(_delta: float) -> void:
	value = -1
	var level: BFLevel = BFLevel.current if is_instance_valid(BFLevel.current) else null
	var player: BFPlayer = BF.api.players.get_player(player_index)
	if level != null and level.objectives != null and player != null and is_instance_valid(player.active_character):
		for entry: BFObjectiveTracker.Entry in level.objectives.get_active():
			var goal: BFLevelObject = level.find_object(entry.data.target)
			if goal != null:
				var way: Vector3 = goal.global_position - (player.active_character as Node3D).global_position
				value = roundi(way.length())
				_angle = Vector2(way.x, way.z).angle()
				break
	elif not BFBinding.preview.is_empty():
		value = 24
		_angle = -0.6
	queue_redraw()


func _draw() -> void:
	if value < 0:
		return
	var radius: float = size.y * 0.5
	draw_circle(Vector2.ONE * radius, radius, Color(0.05, 0.06, 0.1, 0.8))
	var tip: Vector2 = Vector2.from_angle(_angle)
	draw_colored_polygon(PackedVector2Array([
		Vector2.ONE * radius + tip * radius * 0.8, Vector2.ONE * radius + tip.rotated(2.5) * radius * 0.6, Vector2.ONE * radius + tip.rotated(-2.5) * radius * 0.6,
	]), color)
	if show_distance:
		draw_string_outline(ThemeDB.fallback_font, Vector2(size.y + 6.0, radius + font_size * 0.36), "%d m" % value, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 5, Color.BLACK)
		draw_string(ThemeDB.fallback_font, Vector2(size.y + 6.0, radius + font_size * 0.36), "%d m" % value, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
