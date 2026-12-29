@tool
class_name BFWidget
extends Control
## Base class of HUD widgets and menu elements. Exported properties can be set and bound in the HUD Creator.

var data: BFWidgetData
var player_index: int = 0
var look: BFHudTheme

var _last_value: Variant = null
var _has_value: bool = false
var _animation: BFWidgetAnimation
var _animation_time: float = 0.0
var _base_position: Vector2
var _was_shown: bool = true


func setup(widget_data: BFWidgetData, for_player: int, theme_data: BFHudTheme) -> void:
	data = widget_data
	player_index = for_player
	look = theme_data
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for property: StringName in data.properties:
		set(property, data.properties[property])
	update_bindings()
	_build()


## Create child controls here.
func _build() -> void:
	pass


## Called every frame after the bindings were read.
func _refresh(_delta: float) -> void:
	pass


## The value whose changes start the animations. The default is the property "value".
func get_watched_value() -> Variant:
	return get(&"value")


func place(parent_size: Vector2) -> void:
	var rect: Rect2 = data.get_rect_in(parent_size)
	_base_position = rect.position
	position = rect.position
	size = rect.size
	pivot_offset = rect.size * 0.5


func update_bindings() -> void:
	for property: StringName in data.bindings:
		var value: Variant = BFBinding.read(data.bindings[property], player_index)
		if value != null:
			set(property, value)


func _process(delta: float) -> void:
	if data == null:
		return
	var shown: bool = BFBinding.check(data.visible_if, player_index)
	if shown != _was_shown:
		_was_shown = shown
		play_state("show" if shown else "hide")
	visible = shown or (_animation != null and _animation.state == "hide")
	if not visible:
		return
	update_bindings()
	_watch()
	_animate(delta)
	_refresh(delta)


func play_state(state: String) -> void:
	for animation: BFWidgetAnimation in data.animations:
		if animation.state == state:
			_animation = animation
			_animation_time = 0.0
			return


func _watch() -> void:
	var value: Variant = get_watched_value()
	if value is Array or value is Dictionary:
		value = hash(value)
	if _has_value and typeof(value) == typeof(_last_value) and value != _last_value:
		if value is int or value is float:
			play_state("increase" if value > _last_value else "decrease")
		play_state("change")
	_last_value = value
	_has_value = true


func _animate(delta: float) -> void:
	if _animation == null:
		play_state("idle")
		if _animation == null:
			return
	_animation_time += delta
	var progress: float = minf(_animation_time / _animation.seconds, 1.0)
	var pose: Dictionary = _animation.sample(progress)
	position = _base_position + (pose["offset"] as Vector2)
	scale = pose["scale"]
	rotation_degrees = pose["rotation"]
	modulate = pose["color"]
	var frame: int = _animation.get_frame(progress)
	if frame >= 0 and get(&"frame") != null:
		set(&"frame", frame)
	if progress >= 1.0:
		_animation = null


## Child widgets for containers and screens.
static func create(widget_data: BFWidgetData, for_player: int, theme_data: BFHudTheme) -> BFWidget:
	var widget: BFWidget = BF.api.hud.create_widget(widget_data.type)
	if widget == null:
		return null
	widget.name = widget_data.name.validate_node_name() if not widget_data.name.is_empty() else "Widget"
	widget.setup(widget_data, for_player, theme_data)
	return widget
