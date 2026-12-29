@tool
class_name BFPhaseBar
extends Control
## Health of a boss from left to right, one color per phase. Click a phase to edit it.

signal phase_clicked(index: int)

const COLORS: Array[Color] = [Color("4caf50"), Color("f2b705"), Color("e8651a"), Color("d32f3c"), Color("8e44ad"), Color("3f7fd0")]

var boss: BFBossDefinition
var selected: int = 0


func _init() -> void:
	custom_minimum_size = Vector2(200.0, 46.0) * BFEditorUI.scale()


func show_boss(def: BFBossDefinition, index: int) -> void:
	boss = def
	selected = index
	queue_redraw()


## Part of the bar that belongs to a phase, 0 to 1 from the left.
func get_span(index: int) -> Vector2:
	var starts: PackedFloat32Array = PackedFloat32Array()
	for number: int in boss.phases.size():
		var phase: BFBossPhase = boss.phases[number]
		# Phases that do not start by health share the space evenly.
		var start: float = 0.0 if number == 0 else 1.0 - phase.at_health
		if number > 0 and phase.trigger != BFBossPhase.Trigger.HEALTH:
			start = float(number) / boss.phases.size()
		starts.append(maxf(start, starts[-1] if number > 0 else 0.0))
	return Vector2(starts[index], starts[index + 1] if index + 1 < starts.size() else 1.0)


func _draw() -> void:
	if boss == null:
		return
	for index: int in boss.phases.size():
		var span: Vector2 = get_span(index) * size.x
		var rect: Rect2 = Rect2(span.x, 4.0, maxf(span.y - span.x - 2.0, 4.0), size.y - 8.0)
		draw_rect(rect, COLORS[index % COLORS.size()].darkened(0.0 if index == selected else 0.45))
		if index == selected:
			draw_rect(rect, Color.WHITE, false, 2.0)
		var phase: BFBossPhase = boss.phases[index]
		var text: String = "%d %s" % [index + 1, phase.display_name]
		draw_string(get_theme_default_font(), Vector2(span.x + 8.0, size.y * 0.62), text, HORIZONTAL_ALIGNMENT_LEFT, maxf(rect.size.x - 12.0, 1.0), int(14.0 * BFEditorUI.scale()), Color.WHITE)


func _gui_input(event: InputEvent) -> void:
	var button: InputEventMouseButton = event as InputEventMouseButton
	if button == null or not button.pressed or button.button_index != MOUSE_BUTTON_LEFT or boss == null:
		return
	for index: int in boss.phases.size():
		var span: Vector2 = get_span(index) * size.x
		if button.position.x >= span.x and button.position.x < span.y:
			phase_clicked.emit(index)
			return
