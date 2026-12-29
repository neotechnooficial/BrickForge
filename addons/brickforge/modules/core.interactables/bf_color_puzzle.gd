@tool
class_name BFColorPuzzle
extends BFLevelObject
## Floor tiles that change color when stepped on. Match the small pattern to solve it.

@export var opens: Array[StringName] = []
## Wanted color index per tile, row by row.
@export var goal: PackedInt32Array = PackedInt32Array([0, 1, 2, 1])
@export_range(1, 6) var columns: int = 2
@export var colors: Array[Color] = [Color("d23b3b"), Color("3a7bd5"), Color("f2cd37")]
@export var tile_size: float = 1.6

var state: PackedInt32Array = PackedInt32Array()
var is_solved: bool = false
var _tiles: Array[MeshInstance3D] = []
var _standing: Dictionary[BFCharacter, int] = {}


func _ready() -> void:
	for index: int in goal.size():
		state.append((goal[index] + 1 + index % maxi(colors.size() - 1, 1)) % colors.size())
		var box: BoxMesh = BoxMesh.new()
		box.size = Vector3(tile_size * 0.94, 0.08, tile_size * 0.94)
		var tile: MeshInstance3D = BFShape.mesh(box, colors[state[index]], _place(index) + Vector3.UP * 0.04)
		add_child(tile)
		_tiles.append(tile)
		var hint: BoxMesh = BoxMesh.new()
		hint.size = Vector3(0.36, 0.36, 0.08)
		@warning_ignore("integer_division")
		var row: int = index / columns
		add_child(BFShape.mesh(hint, colors[goal[index]], Vector3((index % columns - (columns - 1) * 0.5) * 0.4, 2.4 - row * 0.4, _place(0).z - tile_size), true))


func _place(index: int) -> Vector3:
	var rows: int = ceili(goal.size() / float(columns))
	@warning_ignore("integer_division")
	return Vector3((index % columns - (columns - 1) * 0.5) * tile_size, 0.0, (index / columns - (rows - 1) * 0.5) * tile_size)


func _physics_process(_delta: float) -> void:
	if is_solved or not is_enabled:
		return
	for node: Node in get_tree().get_nodes_in_group(BFCharacter.GROUP):
		var character: BFCharacter = node
		# Partners would undo the work of the player.
		if character.get_player() == null:
			continue
		var tile: int = _find_tile(character.global_position)
		if tile != _standing.get(character, -1):
			_standing[character] = tile
			if tile >= 0:
				step(tile)


func _find_tile(point: Vector3) -> int:
	var local: Vector3 = global_transform.affine_inverse() * point
	if local.y < -0.3 or local.y > 0.6:
		return -1
	for index: int in goal.size():
		var offset: Vector3 = (local - _place(index)).abs()
		if maxf(offset.x, offset.z) < tile_size * 0.42:
			return index
	return -1


func step(index: int) -> void:
	state[index] = (state[index] + 1) % colors.size()
	_tiles[index].material_override = BFShape.material(colors[state[index]])
	BFAudio.get_default().play_at(&"switch", global_position, 1.0 + state[index] * 0.2)
	if state == goal:
		is_solved = true
		BFAudio.get_default().play_at(&"build_done", global_position)
		send(&"activated")
		for target_name: StringName in opens:
			var target: BFLevelObject = level.find_object(target_name) if level != null else null
			if target != null:
				target.run_action(&"open")


func get_logic_events() -> Array[StringName]:
	return [&"activated"]


func describe_for_solver(info: BFSolveInfo) -> void:
	info.required = BFTagRequirement.new()
	info.reach = 2.0
