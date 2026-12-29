@tool
class_name BFPhotoSpot
extends BFInteractable
## Place to take a picture from. Everybody poses.

## Object that must be there, for example a rare animal. Empty photographs the party.
@export var target: StringName = &""

var _flash: ColorRect


func _ready() -> void:
	use_animation = &"use"
	add_child(BFShape.cylinder(0.8, 0.08, Color("ffffff"), true))
	add_child(BFShape.label("📷", 1.6))


func _on_begin(character: BFCharacter) -> void:
	character.stop_using()
	var subject: BFLevelObject = level.find_object(target) if level != null and not target.is_empty() else null
	if not target.is_empty() and (subject == null or not subject.is_visible_in_tree()):
		BFHud.show_message(tr("There is nothing to photograph right now."))
		return
	for member: BFCharacter in level.get_party():
		if member.global_position.distance_to(global_position) < 6.0:
			member.play_action(&"wave", 1.4)
	BFAudio.get_default().play(&"scan")
	var layer: CanvasLayer = CanvasLayer.new()
	layer.layer = 40
	_flash = ColorRect.new()
	_flash.color = Color.WHITE
	_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_flash)
	add_child(layer)
	var tween: Tween = create_tween()
	tween.tween_property(_flash, ^"color:a", 0.0, 0.6)
	tween.tween_callback(layer.queue_free)
	activate(character)
	send(&"photographed", {&"character": character})


func get_logic_events() -> Array[StringName]:
	return [&"photographed", &"activated"]


func describe_for_solver(info: BFSolveInfo) -> void:
	info.required = required
	info.reach = radius
	info.events = [&"photographed", &"activated"]
