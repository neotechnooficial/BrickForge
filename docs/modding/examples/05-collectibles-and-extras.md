# Collectibles, currencies and extras

**You make:** a comic to find, a second currency (gems for beating bosses) and an extra for the shop.  
**Files:** `module.json`, `module.gd`, `slow_enemies.gd`. The `module.json` is the usual one ([how](README.md#how-to-use-a-page)).

**Try it when it is done:**
1. **Levels**: place a *Collectible* and choose `me.comic` as its type.
2. **HUD & Menus**: add a text with `Gems: {gems.count}`.
3. The extra *Sleepy Enemies* is for sale in the shop. Switch it on in the Extras menu.

## How it works
```gdscript
# file: slow_enemies.gd
@tool
extends BFExtraEffect
## An extra that slows enemies down. "value" comes from the extra.


func tick(level: BFLevel, _delta: float) -> void:
	for node: Node in level.get_tree().get_nodes_in_group(BFCharacter.GROUP):
		var character: BFCharacter = node as BFCharacter
		if character.team == &"enemy":
			character.speed_factor = extra.value
```
```gdscript
# file: module.gd
@tool
extends BFModule

const GEMS: StringName = &"me.gems"

var _api: BFApi


func _register(api: BFApi) -> void:
	_api = api
	# Something to find. It appears in the Level Editor, the HUD, the results and the completion percent.
	api.content.add(&"collectible_types", BFCollectibleType.make(&"me.comic", "Comic", "Comics", Color("ff7ab0"), "crate"))

	# A second currency, saved with the game. In the HUD Creator: {gems.count}
	api.save.register_section(GEMS, 1, {"count": 0})
	api.events.declare(&"me.gems_changed", {&"count": TYPE_INT})
	api.hud.register_source(&"gems", func(_player: int) -> Variant: return {"count": get_gems()})
	api.events.subscribe(&"boss_defeated", func(_event: BFEvent) -> void: add_gems(5))

	# An extra in the shop: id, name, description, effect, value, price in studs.
	api.registry.register(&"extra_effects", &"me.slow_enemies", preload("slow_enemies.gd"))
	api.content.add(&"extras", BFExtra.make(&"me.slow", "Sleepy Enemies", "Enemies walk slowly.", &"me.slow_enemies", 0.5, 50000))


func get_gems() -> int:
	return int(_api.save.get_section(GEMS).get("count", 0))


func add_gems(amount: int) -> void:
	_api.save.get_section(GEMS)["count"] = get_gems() + amount
	_api.events.emit(&"me.gems_changed", {&"count": get_gems()})


## Returns false when there are not enough gems.
func spend_gems(amount: int) -> bool:
	if get_gems() < amount:
		return false
	add_gems(-amount)
	return true
```
Names, colors, icons and prices can be changed later on the page **Collectibles & Economy**, without touching the module.
Stud kinds and multipliers belong to the service `economy`, see [Services and events](09-services-and-events.md).
