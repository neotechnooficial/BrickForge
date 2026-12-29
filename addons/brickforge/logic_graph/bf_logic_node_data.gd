@tool
class_name BFLogicNodeData
extends Resource
## One box of a logic graph.

@export var id: int = 0
@export var type: StringName
@export var position: Vector2
@export var properties: Dictionary[StringName, Variant] = {}
