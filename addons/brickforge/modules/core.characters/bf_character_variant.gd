@tool
class_name BFCharacterVariant
extends Resource
## Another outfit of a character. Empty lists keep the values of the character.

@export var id: StringName
@export var display_name: String = "Outfit"
@export var appearance: BFFigureAppearance
## Your own picture of this outfit. Empty uses the icon of the character, or a drawn picture.
@export var icon: Texture2D
@export var tags: Array[StringName] = []
@export var abilities: Array[BFAbility] = []
## Outfits are available from the beginning when this is empty.
@export var unlock: BFUnlockRule
