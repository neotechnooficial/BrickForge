@tool
class_name BFTravelBoard
extends VBoxContainer
## The map between worlds. Drag the worlds to their places.

var undo_redo: EditorUndoRedoManager
var history: BFEditHistory
var changed: Array[BFWorldDef] = []

var _board: Control = Control.new()
var _status: Label
var _dragged: BFWorldDef
var _start: Vector2


func _ready() -> void:
	history = BFEditHistory.new(undo_redo)
	history.context = self
	_status = BFEditorUI.label("", true)
	add_child(BFEditorUI.row([BFEditorUI.button("Save", save), BFEditorUI.label("Drag the worlds. Players see this map at travel points of the kind \"worlds\".", true)]))
	_board.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_board.clip_contents = true
	_board.draw.connect(_draw_board)
	_board.gui_input.connect(_on_input)
	add_child(_board)
	add_child(_status)


func refresh() -> void:
	_board.queue_redraw()


static func get_worlds() -> Array[BFWorldDef]:
	var result: Array[BFWorldDef] = []
	for id: StringName in BF.api.content.get_ids(&"worlds"):
		result.append(BF.api.content.get_item(&"worlds", id) as BFWorldDef)
	return result


func _draw_board() -> void:
	_board.draw_rect(Rect2(Vector2.ZERO, _board.size), Color("21506b"))
	for world: BFWorldDef in get_worlds():
		var at: Vector2 = world.map_position * _board.size
		_board.draw_circle(at, 34.0, world.map_color)
		_board.draw_string(get_theme_default_font(), at + Vector2(-100, 54), world.display_name, HORIZONTAL_ALIGNMENT_CENTER, 200, 16)


func _on_input(event: InputEvent) -> void:
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click != null and click.button_index == MOUSE_BUTTON_LEFT:
		if click.pressed:
			for world: BFWorldDef in get_worlds():
				if (world.map_position * _board.size).distance_to(click.position) < 36.0:
					_dragged = world
					_start = world.map_position
		elif _dragged != null:
			var goal: Vector2 = _dragged.map_position
			_dragged.map_position = _start
			move_world(_dragged, goal)
			_dragged = null
	elif event is InputEventMouseMotion and _dragged != null:
		_dragged.map_position = ((event as InputEventMouseMotion).position / _board.size).clamp(Vector2.ONE * 0.05, Vector2.ONE * 0.95)
		_board.queue_redraw()


func move_world(world: BFWorldDef, place: Vector2) -> void:
	if world not in changed:
		changed.append(world)
	history.set_value("Move %s" % world.display_name, world, &"map_position", place, _board.queue_redraw)


func save() -> void:
	for world: BFWorldDef in changed:
		if not world.resource_path.is_empty():
			BFEditorUI.save_resource(world, world.resource_path)
	_status.text = "Saved %d worlds" % changed.size()
	changed.clear()
