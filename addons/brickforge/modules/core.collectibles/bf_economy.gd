@tool
class_name BFEconomy
extends RefCounted
## Stud values, multipliers and pickup rules. Replaceable service "economy".

## Stud kinds from high to low: [id, value, color].
var stud_kinds: Array[Array] = []
## Factors of active extras. All are multiplied.
var multipliers: Array[int] = []
var magnet_radius: float = 1.6
var pickup_radius: float = 0.75


func _init() -> void:
	apply_settings(BFEconomySettings.make_default())


func apply_settings(settings: BFEconomySettings) -> void:
	magnet_radius = settings.magnet_radius
	var kinds: Array[BFStudKind] = settings.stud_kinds.filter(func(kind: BFStudKind) -> bool: return kind != null and kind.value > 0)
	if kinds.is_empty():
		kinds = BFEconomySettings.make_default().stud_kinds
	kinds.sort_custom(func(a: BFStudKind, b: BFStudKind) -> bool: return a.value > b.value)
	stud_kinds.clear()
	for kind: BFStudKind in kinds:
		stud_kinds.append([kind.id, kind.value, kind.color])


func get_multiplier() -> int:
	var result: int = 1
	for factor: int in multipliers:
		result *= factor
	return result


## Splits a value into studs, using at most [param limit] pieces when possible.
func split(value: int, limit: int = 14) -> Array[int]:
	var result: Array[int] = []
	var left: int = value
	for index: int in stud_kinds.size():
		var worth: int = stud_kinds[index][1]
		while left >= worth and result.size() < limit + 10:
			# Prefer many small studs when they fit.
			var next_worth: int = stud_kinds[index + 1][1] if index + 1 < stud_kinds.size() else 0
			if next_worth > 0 and ceilf(float(left) / next_worth) <= limit - result.size():
				break
			result.append(index)
			left -= worth
	return result


func get_value(kind_index: int) -> int:
	return stud_kinds[kind_index][1]


func find_kind(id: StringName) -> int:
	for index: int in stud_kinds.size():
		if stud_kinds[index][0] == id:
			return index
	return stud_kinds.size() - 1


func collect(character: BFCharacter, value: int) -> void:
	var player: BFPlayer = character.get_player() if character != null else null
	var earned: int = value * get_multiplier()
	var event: BFEvent = BF.api.events.emit(&"studs_collecting", {&"character": character, &"value": earned})
	if event.is_cancelled():
		return
	earned = event.data[&"value"]
	if BFSession.current != null:
		BFSession.current.add_studs(earned, player.index if player != null else 0)
	BF.api.events.emit(&"studs_collected", {&"character": character, &"value": earned})
