@tool
class_name BFAbilityTag
extends Resource
## An ability tag such as "grapple". Characters have tags; obstacles require them.

@export var id: StringName
@export var display_name: String
@export_multiline var description: String
@export var color: Color = Color.WHITE
@export var icon: Texture2D


static func make(tag_id: StringName, name: String, tag_color: Color, text: String) -> BFAbilityTag:
	var tag: BFAbilityTag = BFAbilityTag.new()
	tag.id = tag_id
	tag.display_name = name
	tag.color = tag_color
	tag.description = text
	return tag
