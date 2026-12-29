@tool
class_name BFItemSlot
extends BFInteractable
## Lock, battery holder or pedestal that needs carried items.

@export var kind: StringName = &"key"
@export_range(1, 12) var needed: int = 1
@export var size: Vector3 = Vector3(1.0, 0.32, 1.0)
@export var color: Color = Color("5a5f66")

var filled: int = 0


func _ready() -> void:
	show_body(size, color)


func can_use(character: BFCharacter) -> bool:
	var item: BFCarryItem = character.carried as BFCarryItem
	return item != null and item.kind == kind and super(character)


func _on_begin(character: BFCharacter) -> void:
	var item: BFCarryItem = character.carried as BFCarryItem
	character.stop_using()
	item.take()
	item.global_position = global_transform * Vector3((filled - (needed - 1) * 0.5) * 0.5, size.y, 0.0)
	filled += 1
	BFAudio.get_default().play_at(&"switch", global_position)
	send(&"item_placed", {&"character": character})
	if filled >= needed:
		is_enabled = false
		activate(character)


func get_logic_events() -> Array[StringName]:
	return [&"activated", &"item_placed"]


func describe_for_solver(info: BFSolveInfo) -> void:
	info.set_meta(&"needs_kind", kind)
	info.events = [&"activated", &"item_placed"]
