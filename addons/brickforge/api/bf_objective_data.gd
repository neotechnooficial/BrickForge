@tool
class_name BFObjectiveData
extends Resource
## One step of a level. The registry category "objectives" holds the rules of each kind.

@export var id: StringName
@export var text: String = "Do something"
## Registered objective kind, such as core.reach or core.defeat.
@export var kind: StringName = &"core.event"
## Name of the object or enemy group the objective is about.
@export var target: StringName
## Logic event of the target that completes a core.event objective.
@export var event: StringName = &"activated"
@export_range(1, 999) var amount: int = 1
## Objectives with the same step are active together.
@export var step: int = 0
@export var is_optional: bool = false
