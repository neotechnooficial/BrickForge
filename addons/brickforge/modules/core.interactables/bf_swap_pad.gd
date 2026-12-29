@tool
class_name BFSwapPad
extends BFInteractable
## Pad that changes the outfit, or gives a tool or tags for the rest of the level.

## Outfit of the character that is put on. Empty with no tags takes the outfit off.
@export var variant: StringName = &""
## Tags that everybody gets here, for example from a borrowed tool.
@export var gives_tags: Array[StringName] = []
@export var color: Color = Color("8e5bd0")
@export var label: String = ""


func _ready() -> void:
	add_child(BFShape.cylinder(0.8, 0.12, color, true))
	var text: String = label if not label.is_empty() else String(variant).capitalize()
	if not text.is_empty():
		add_child(BFShape.label(text, 2.4))


func can_use(character: BFCharacter) -> bool:
	return super(character) and (not gives_tags.is_empty() or variant.is_empty() or _find(character) != null)


func _find(character: BFCharacter) -> BFCharacterVariant:
	for outfit: BFCharacterVariant in character.def.variants:
		if outfit.id == variant:
			return outfit
	return null


func _on_begin(character: BFCharacter) -> void:
	character.stop_using()
	for tag: StringName in gives_tags:
		if tag not in character.extra_tags:
			character.extra_tags.append(tag)
	if gives_tags.is_empty() or not variant.is_empty():
		character.set_variant(_find(character))
	BFVfx.get_default().sparkle(global_position + Vector3.UP, color, 24)
	BFAudio.get_default().play_at(&"swap", global_position)
	activate(character)


func describe_for_solver(info: BFSolveInfo) -> void:
	info.set_meta(&"variant", variant)
	info.set_meta(&"gives_tags", gives_tags)
