@tool
class_name BFUnlockRule
extends Resource
## How something becomes available.

enum Kind {
	START, ## From the beginning.
	STORY, ## After finishing [member level].
	TOKEN, ## Find the token, then buy it.
	BUY, ## Buy it in the shop.
	MINIKIT, ## Collect all minikits of [member level].
	GOLD_BRICKS, ## Have [member amount] gold bricks.
	CUSTOM, ## A module or the Logic Graph unlocks it.
}

@export var kind: BFUnlockRule.Kind = Kind.START
@export var level: StringName
@export var price: int = 0
@export var amount: int = 0
