@tool
class_name BFMinimapWidget
extends BFWidget
## Map of the surroundings: walls, players, the objective, and collectibles while a detector is on.

## Meters from the middle to the edge.
@export_range(5.0, 200.0, 1.0) var view_range: float = 25.0
@export var background: Color = Color(0.08, 0.12, 0.18, 0.8)
@export var ground: Color = Color(0.36, 0.44, 0.52)
@export var player_color: Color = Color("5aa9ff")
@export var objective_color: Color = Color("ffd23c")

var value: int = 0
var _blocks: Array[Rect2] = []
var _level_id: int = 0


func _build() -> void:
	clip_contents = true


func _refresh(_delta: float) -> void:
	queue_redraw()


func _collect_blocks(level: BFLevel) -> void:
	_level_id = level.get_instance_id()
	_blocks.clear()
	# Read from the data, because worlds create only what is near.
	for object: BFObjectData in level.data.objects:
		if object.type == &"core.block":
			var extent: Vector3 = (object.transform.basis * (object.properties.get(&"size", Vector3(4.0, 0.48, 4.0)) as Vector3)).abs()
			_blocks.append(Rect2(object.transform.origin.x - extent.x * 0.5, object.transform.origin.z - extent.z * 0.5, extent.x, extent.z))


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), background)
	var level: BFLevel = BFLevel.current if is_instance_valid(BFLevel.current) else null
	var player: BFPlayer = BF.api.players.get_player(player_index)
	if level != null and level.objectives != null and player != null and is_instance_valid(player.active_character):
		if level.get_instance_id() != _level_id:
			_collect_blocks(level)
		var middle: Vector3 = (player.active_character as Node3D).global_position
		var center: Vector2 = Vector2(middle.x, middle.z)
		var factor: float = size.y * 0.5 / view_range
		for block: Rect2 in _blocks:
			draw_rect(Rect2((block.position - center) * factor + size * 0.5, block.size * factor), ground)
		for marker: Array in level.get_map_markers():
			_dot(marker[0] as Vector3, center, factor, marker[1] as Color, 4.5)
		for entry: BFObjectiveTracker.Entry in level.objectives.get_active():
			var goal: BFLevelObject = level.find_object(entry.data.target)
			if goal != null:
				_dot(goal.global_position, center, factor, objective_color, 6.0)
		if BFDetector.is_on():
			for object: BFLevelObject in BFDetector.get_shown():
				_dot(object.global_position, center, factor, Color("40e0d0"), 4.0)
		for other: BFPlayer in BF.api.players.get_players():
			if is_instance_valid(other.active_character):
				_dot((other.active_character as Node3D).global_position, center, factor, player_color if other == player else Color("ff8a5a"), 5.0)
	elif Engine.is_editor_hint() or not BFBinding.preview.is_empty():
		draw_rect(Rect2(size * 0.2, size * Vector2(0.5, 0.3)), ground)
		draw_circle(size * 0.5, 5.0, player_color)
		draw_circle(size * Vector2(0.8, 0.25), 6.0, objective_color)
	draw_rect(Rect2(Vector2.ZERO, size), Color(1.0, 1.0, 1.0, 0.7), false, 2.0)


## Things outside the map stay visible at its edge.
func _dot(place: Vector3, center: Vector2, factor: float, tint: Color, radius: float) -> void:
	var point: Vector2 = (Vector2(place.x, place.z) - center) * factor + size * 0.5
	point = point.clamp(Vector2.ONE * radius, size - Vector2.ONE * radius)
	draw_circle(point, radius + 1.5, Color.BLACK)
	draw_circle(point, radius, tint)
