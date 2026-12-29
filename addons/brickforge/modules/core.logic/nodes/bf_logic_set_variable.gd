@tool
extends BFLogicNode
## Changes a variable.

@export_enum("level", "save", "global") var scope: String = "level"
@export var variable: StringName = &"counter"
@export_enum("set", "add", "toggle") var change: String = "add"
@export var value: String = "1"


func describe() -> String:
	return "%s %s %s" % [variable, {"set": "=", "add": "+", "toggle": "on/off"}[change], value if change != "toggle" else ""]


func _run(_input: int, data: Dictionary) -> void:
	var result: Variant = value
	var before: Variant = BF.api.logic.get_variable(scope, variable)
	match change:
		"add":
			result = str(before).to_float() + value.to_float()
		"toggle":
			result = 0.0 if str(before).to_float() != 0.0 else 1.0
		_:
			if value.is_valid_float():
				result = value.to_float()
	BF.api.logic.set_variable(scope, variable, result)
	go(0, data)
