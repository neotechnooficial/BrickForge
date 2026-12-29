@tool
class_name BFMenus
extends CanvasLayer
## Shows menu screens and runs button actions such as "goto:options" or "play:level_1". Service "menus".

const PAUSE_REASON: StringName = &"menu"

var stack: Array[StringName] = []
## Values that screens can read with the path "menu.values[name]".
var values: Dictionary[String, Variant] = {}

var _root: Control
var _screen: BFScreenData
var _look: BFHudTheme
var _actions: Dictionary[String, Callable] = {}


static func get_default() -> BFMenus:
	return BF.service(&"menus") as BFMenus


func _init() -> void:
	layer = 50
	process_mode = Node.PROCESS_MODE_ALWAYS
	register_action("goto", func(argument: String) -> void: open(StringName(argument)))
	register_action("back", func(_argument: String) -> void: back())
	register_action("close", func(_argument: String) -> void: close_all())
	register_action("quit", func(_argument: String) -> void: get_tree().quit())
	register_action("event", func(argument: String) -> void: BF.api.events.emit(StringName(argument)))
	register_action("set", _set_value)


## Adds a button action. [param run] is called as run(argument: String).
func register_action(id: String, run: Callable) -> void:
	_actions[id] = run


func run_action(action: String) -> void:
	for part: String in action.split(";", false):
		var pieces: PackedStringArray = part.strip_edges().split(":", true, 1)
		var run: Callable = _actions.get(pieces[0], Callable())
		if run.is_valid():
			run.call(pieces[1] if pieces.size() > 1 else "")
		else:
			BFLog.warn(&"menus", "Unknown action '%s'." % pieces[0])


func _set_value(argument: String) -> void:
	var pair: PackedStringArray = argument.split("=", true, 1)
	values[pair[0]] = pair[1] if pair.size() > 1 else ""


func is_open() -> bool:
	return not stack.is_empty()


func get_current() -> StringName:
	return stack[-1] if is_open() else &""


## Project screens replace built-in screens with the same id.
static func find_screen(id: StringName) -> BFScreenData:
	var screen: BFScreenData = BF.api.content.get_item(&"screens", id) as BFScreenData
	return screen if screen != null else BF.api.registry.get_entry(&"menu_screens", id) as BFScreenData


func open(id: StringName) -> void:
	if find_screen(id) == null:
		BFLog.error(&"menus", "Unknown screen '%s'." % id)
		return
	stack.append(id)
	_show()


func back() -> void:
	if is_open():
		stack.pop_back()
	_show()


func close_all() -> void:
	stack.clear()
	_show()


## Builds the current screen again, for example after buying something.
func refresh() -> void:
	var focus: Control = _root.get_viewport().gui_get_focus_owner() if _root != null else null
	var focus_name: String = String(focus.name) if focus != null else ""
	_show(false)
	if _root != null and not focus_name.is_empty():
		var again: Control = _root.find_child(focus_name, true, false) as Control
		if again != null and again.focus_mode != Control.FOCUS_NONE:
			again.grab_focus()


func _show(animated: bool = true) -> void:
	if _root != null:
		_root.queue_free()
		remove_child(_root)
		_root = null
	_screen = find_screen(get_current()) if is_open() else null
	if _screen == null:
		BF.api.time.resume(PAUSE_REASON)
		return
	if _screen.pauses_game:
		BF.api.time.pause(PAUSE_REASON)
	else:
		BF.api.time.resume(PAUSE_REASON)
	_look = BFHud.find_theme()
	_root = Control.new()
	_root.theme = _look.make_theme()
	add_child(_root)
	var shade: ColorRect = ColorRect.new()
	shade.color = _screen.background
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.name = "Shade"
	_root.add_child(shade)
	for widget_data: BFWidgetData in _screen.widgets:
		var widget: BFWidget = BFWidget.create(widget_data, 0, _look)
		if widget != null:
			_root.add_child(widget)
	_arrange()
	_focus_first()
	if animated:
		_transition()
	BF.api.events.emit(&"screen_opened", {&"id": _screen.id})


## The screen "loading" without buttons. It is shown while a scene is loaded.
func make_loading_screen() -> Control:
	var screen: BFScreenData = find_screen(&"loading")
	if screen == null:
		return null
	var theme_data: BFHudTheme = BFHud.find_theme()
	var root: Control = Control.new()
	root.theme = theme_data.make_theme()
	root.process_mode = Node.PROCESS_MODE_ALWAYS
	var window: Vector2 = get_viewport().get_visible_rect().size
	root.scale = Vector2.ONE * window.y / BFHud.DESIGN_SIZE.y
	root.size = window / root.scale.x
	var shade: ColorRect = ColorRect.new()
	shade.color = Color(screen.background, 1.0)
	shade.size = root.size
	root.add_child(shade)
	for widget_data: BFWidgetData in screen.widgets:
		var widget: BFWidget = BFWidget.create(widget_data, 0, theme_data)
		if widget != null:
			root.add_child(widget)
			widget.place(root.size)
	return root


func _process(_delta: float) -> void:
	if _root != null:
		_arrange()


func _arrange() -> void:
	var window: Vector2 = get_viewport().get_visible_rect().size
	var factor: float = window.y / BFHud.DESIGN_SIZE.y
	_root.scale = Vector2.ONE * factor
	_root.size = window / factor
	for child: Node in _root.get_children():
		if child is BFWidget:
			(child as BFWidget).place(_root.size)
		else:
			(child as Control).size = _root.size


func _focus_first() -> void:
	var wanted: Control = null
	if not _screen.first_focus.is_empty():
		wanted = _root.find_child(_screen.first_focus.validate_node_name(), true, false) as Control
	var target: Control = _find_focusable(wanted if wanted != null else _root)
	if target != null:
		target.grab_focus()


static func _find_focusable(node: Node) -> Control:
	var control: Control = node as Control
	if control != null and control.focus_mode == Control.FOCUS_ALL and (control is not BaseButton or not (control as BaseButton).disabled):
		return control
	for child: Node in node.get_children():
		var found: Control = _find_focusable(child)
		if found != null:
			return found
	return null


func _transition() -> void:
	var tween: Tween = _root.create_tween()
	match _screen.transition:
		"fade":
			_root.modulate.a = 0.0
			tween.tween_property(_root, ^"modulate:a", 1.0, 0.18)
		"slide":
			_root.position.x = get_viewport().get_visible_rect().size.x
			tween.tween_property(_root, ^"position:x", 0.0, 0.25).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		"bricks":
			# Widgets drop in one after another like bricks.
			tween.set_parallel()
			var index: int = 0
			for child: Node in _root.get_children():
				if child is BFWidget:
					var widget: BFWidget = child
					widget.modulate.a = 0.0
					tween.tween_property(widget, ^"modulate:a", 1.0, 0.12).set_delay(index * 0.05)
					index += 1


func _unhandled_input(event: InputEvent) -> void:
	if not is_open():
		if _is_start(event) and BF.api.flow.state in [BFFlowService.State.LEVEL, BFFlowService.State.HUB] and not BF.api.flow.is_loading():
			values["player"] = _get_start_player(event)
			values["can_leave"] = values["player"] > 0
			open(&"pause")
			get_viewport().set_input_as_handled()
		return
	if (event.is_action_pressed(&"ui_cancel") or _is_start(event)) and not _screen.back_action.is_empty():
		run_action(_screen.back_action)
		get_viewport().set_input_as_handled()


func _is_start(event: InputEvent) -> bool:
	return _get_start_player(event) >= 0


func _get_start_player(event: InputEvent) -> int:
	for player: BFPlayer in BF.api.players.get_players():
		if event.is_action_pressed(BFInputBindings.action_name(player.index, &"start")):
			return player.index
	return -1


func play_move_sound() -> void:
	BFAudio.get_default().play(_look.move_sound)


func play_accept_sound() -> void:
	BFAudio.get_default().play(_look.accept_sound)
