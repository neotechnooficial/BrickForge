@tool
class_name BFCraftStation
extends BFInteractable
## Turns loot into something. Shows what is missing.

## Loot collectible id -> amount.
@export var cost: Dictionary[StringName, int] = {}
## Loot the player gets, for traders.
@export var gives: Dictionary[StringName, int] = {}
@export var gives_studs: int = 0
## Can be used again and again.
@export var is_repeatable: bool = false
@export var size: Vector3 = Vector3(1.6, 0.96, 0.8)
@export var color: Color = Color("7a5230")


func _ready() -> void:
	show_body(size, color)
	var parts: PackedStringArray = PackedStringArray()
	for id: StringName in cost:
		var type: BFCollectibleType = BF.api.content.get_item(&"collectible_types", id) as BFCollectibleType
		parts.append("%d %s" % [cost[id], type.plural_name if type != null else String(id)])
	add_child(BFShape.label(", ".join(parts), size.y + 0.6))


func _on_begin(character: BFCharacter) -> void:
	var progress: BFProgress = BF.service(&"progress")
	if not progress.spend_loot(cost):
		BFAudio.get_default().play_at(&"denied", global_position)
		return
	for id: StringName in gives:
		progress.add_loot(id, gives[id])
	if gives_studs > 0 and BFStudField.current != null:
		BFStudField.current.drop(global_position + Vector3.UP * 1.4, gives_studs)
	is_enabled = is_repeatable
	release_users()
	BFAudio.get_default().play_at(&"build_done", global_position)
	BFVfx.get_default().sparkle(global_position + Vector3.UP, Color("ffe08a"), 24)
	activate(character)
