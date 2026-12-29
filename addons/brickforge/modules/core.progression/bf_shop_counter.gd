@tool
class_name BFShopCounter
extends BFInteractable
## Opens a menu screen, by default the shop. Also good for extras, codes and the character workshop.

@export var screen: StringName = &"shop"
@export var title: String = "Shop"
@export var size: Vector3 = Vector3(1.6, 0.96, 0.8)
@export var color: Color = Color("2a7de1")


func _ready() -> void:
	show_body(size, color)
	add_child(BFShape.label(title, size.y + 0.9))


func can_use(character: BFCharacter) -> bool:
	return character.get_player() != null and super(character)


func _on_begin(character: BFCharacter) -> void:
	character.stop_using()
	BFMenus.get_default().open(screen)
	activate(character)


func describe_for_solver(info: BFSolveInfo) -> void:
	info.required = required
	info.reach = radius
	info.events = [&"activated"]
