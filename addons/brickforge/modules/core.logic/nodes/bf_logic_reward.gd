@tool
extends BFLogicNode
## Gives studs, a collectible, loot or a character.

@export_enum("studs", "collectible", "character") var kind: String = "studs"
@export var studs: int = 1000
@export var collectible: StringName = &"core.minikit"
## Unique name of the collectible in this level.
@export var key: String = "reward"
@export var character: StringName


func describe() -> String:
	return "%d studs" % studs if kind == "studs" else String(collectible if kind == "collectible" else character)


func _run(_input: int, data: Dictionary) -> void:
	var receiver: BFCharacter = get_character(data)
	match kind:
		"studs":
			if receiver != null and BFStudField.current != null:
				BFStudField.current.drop(receiver.global_position + Vector3.UP * 2.0, studs)
		"collectible":
			var item: BFCollectible = BFCollectible.new()
			item.type_id = collectible
			item.key = key
			item.level = get_level()
			get_level().add_effect(item)
			item.collect(receiver)
		_:
			(BF.service(&"progress") as BFProgress).unlock_character(character)
	go(0, data)
