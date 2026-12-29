@tool
class_name BFCollectibleType
extends Resource
## A kind of collectible. Rename the built-in ones or create new ones.

enum Scope {
	LEVEL, ## Counted per level, like minikits.
	GLOBAL, ## Found once in the whole game, like tokens.
	LOOT, ## Can be found again and again and is spent for crafting.
}

@export var id: StringName
@export var display_name: String = "Collectible"
@export var plural_name: String = "Collectibles"
@export var icon: Texture2D
@export var color: Color = Color.WHITE
@export_enum("minikit", "brick", "token", "ring", "crate") var shape: String = "minikit"
@export var scope: BFCollectibleType.Scope = Scope.LEVEL
## Gold bricks for finding all of them in a level.
@export var gold_bricks_when_complete: int = 0
## Share of the completion percentage.
@export var completion_weight: float = 1.0


static func make(type_id: StringName, single: String, plural: String, tint: Color, look: String) -> BFCollectibleType:
	var type: BFCollectibleType = BFCollectibleType.new()
	type.id = type_id
	type.display_name = single
	type.plural_name = plural
	type.color = tint
	type.shape = look
	return type


static func find(type_id: StringName) -> BFCollectibleType:
	return BF.api.content.get_item(&"collectible_types", type_id) as BFCollectibleType
