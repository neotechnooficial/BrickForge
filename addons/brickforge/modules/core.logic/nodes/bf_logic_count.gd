@tool
extends BFLogicNode
## Compares a number of the level: players, studs or found collectibles.

@export_enum("players", "studs", "collectibles") var what: String = "players"
@export var collectible: StringName = &"core.minikit"
@export var at_least: int = 2


func get_outputs() -> PackedStringArray:
	return PackedStringArray(["Yes", "No"])


func describe() -> String:
	return "%s ≥ %d" % [String(collectible) if what == "collectibles" else what, at_least]


func _run(_input: int, data: Dictionary) -> void:
	var amount: int = 0
	match what:
		"players":
			amount = BF.api.players.get_players().size()
		"studs":
			amount = BFSession.current.studs if BFSession.current != null else 0
		_:
			amount = BFSession.current.get_count(collectible) if BFSession.current != null else 0
	go(0 if amount >= at_least else 1, data)
