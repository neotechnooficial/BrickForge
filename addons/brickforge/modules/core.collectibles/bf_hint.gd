@tool
class_name BFHint
extends Resource
## A hint that is sold in the shop.

@export var id: StringName
@export var title: String = "Hint"
@export_multiline var text: String = ""
@export var price: int = 1000
