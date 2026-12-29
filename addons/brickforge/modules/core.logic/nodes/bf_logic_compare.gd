@tool
extends BFLogicNode
## Compares a variable.

@export_enum("level", "save", "global") var scope: String = "level"
@export var variable: StringName = &"counter"
@export_enum("=", "≠", "<", "≤", ">", "≥") var operator: String = "="
@export var value: String = "1"


func get_outputs() -> PackedStringArray:
	return PackedStringArray(["Yes", "No"])


func describe() -> String:
	return "%s %s %s" % [variable, operator, value]


func _run(_input: int, data: Dictionary) -> void:
	go(0 if matches(BF.api.logic.get_variable(scope, variable)) else 1, data)


func matches(current: Variant) -> bool:
	var left: String = str(current)
	var both_numbers: bool = left.is_valid_float() and value.is_valid_float()
	match operator:
		"=":
			return is_equal_approx(left.to_float(), value.to_float()) if both_numbers else left == value
		"≠":
			return not is_equal_approx(left.to_float(), value.to_float()) if both_numbers else left != value
		"<":
			return left.to_float() < value.to_float()
		"≤":
			return left.to_float() <= value.to_float()
		">":
			return left.to_float() > value.to_float()
	return left.to_float() >= value.to_float()
