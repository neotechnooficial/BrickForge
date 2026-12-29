@tool
class_name BFScreenPage
extends BFWidgetPage
## Menu screens such as title, pause and shop.


func _ready() -> void:
	setup_widgets(&"screens", "screen")


func _make_new() -> Resource:
	return BFDefaultScreens.screen(&"", [BFDefaultScreens.label("New Screen", 60, 40), BFDefaultScreens.button("Back", "back", 560)])


func _show_canvas() -> void:
	canvas.show_widgets(get_widgets(), BFHud.find_theme(), (item as BFScreenData).background)
	var problems: PackedStringArray = get_problems()
	_status.text = "✔ No problems" if problems.is_empty() else "✘ " + "   ✘ ".join(problems)


func get_problems() -> PackedStringArray:
	var result: PackedStringArray = PackedStringArray()
	var screen: BFScreenData = item as BFScreenData
	var has_way_out: bool = not screen.back_action.is_empty() or screen.id in [&"loading"]
	for data: BFWidgetData in get_all_widgets():
		var action: String = str(data.properties.get(&"action", "")) if data.type == &"core.button" else ""
		has_way_out = has_way_out or not action.is_empty()
		for part: String in action.split(";", false):
			var target: String = part.strip_edges().trim_prefix("goto:")
			if part.strip_edges().begins_with("goto:") and not BF.api.content.has_item(&"screens", StringName(target)):
				result.append("%s: the screen '%s' does not exist." % [data.name, target])
	if not has_way_out:
		result.append("Players cannot leave this screen.")
	return result
