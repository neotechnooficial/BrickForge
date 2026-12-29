# Services and events

**You make:** other rules for the whole game: low gravity, defeat for free, double studs, stronger blows and a camera from above.  
**Files:** `module.json`, `module.gd` and one file for each rule.

**Try it when it is done:**
1. Switch the module on and play any level. You jump higher, look from above and cannot be hurt.
2. Remove one of the lines with `replace` in `module.gd` and play again. That rule is back to normal.

## How it works
A service is a rule of the game that a module can replace. Extend the original class and change what you need.
List the owner in `depends`, so it is loaded first.

```json
// file: module.json
{
  "id": "me.services_and_events",
  "name": "Other Rules",
  "version": "1.0.0",
  "api_version": "^1.0",
  "entry": "module.gd",
  "depends": ["core.combat@^1.0", "core.characters@^1.0", "core.collectibles@^1.0"]
}
```
```gdscript
# file: moon_movement.gd
@tool
extends BFMovementController
## Low gravity.


func _init() -> void:
	gravity = 9.0
	air_control = 0.9
```
```gdscript
# file: kind_death.gd
@tool
extends BFDeathPolicy
## Defeat costs nothing.


func charge_penalty(_character: BFCharacter) -> void:
	pass
```
```gdscript
# file: rich_economy.gd
@tool
extends BFEconomy
## Everything is worth twice as much on top of all extras.


func get_multiplier() -> int:
	return super() * 2
```
```gdscript
# file: strong_combat.gd
@tool
extends BFCombatSystem
## Heavy blows do more.


func get_damage(character: BFCharacter, hit: BFHit) -> int:
	return super(character, hit) + (1 if hit.is_heavy else 0)
```
```gdscript
# file: top_camera.gd
@tool
extends BFCameraMode
## Looks down from above.

@export var height: float = 14.0


func compute(current: Transform3D, targets: Array[Node3D], delta: float) -> Transform3D:
	var center: Vector3 = center_of(targets)
	return current.interpolate_with(look(center + Vector3(0.0, height, 0.1), center), smoothing(6.0, delta))
```
```gdscript
# file: module.gd
@tool
extends BFModule


func _register(api: BFApi) -> void:
	api.services.replace(&"movement", preload("moon_movement.gd").new())
	api.services.replace(&"death_policy", preload("kind_death.gd").new())
	api.services.replace(&"economy", preload("rich_economy.gd").new())
	api.services.replace(&"combat", preload("strong_combat.gd").new())
	# High priorities run first. A cancelled event stops the normal behavior.
	api.events.subscribe(&"character_damaged", _protect_players, 100)
	api.events.subscribe(&"level_started", func(_event: BFEvent) -> void: api.camera.set_mode(preload("top_camera.gd").new()))


func _protect_players(event: BFEvent) -> void:
	var character: BFCharacter = event.data[&"character"]
	if character.get_player() != null:
		event.cancel()
```
Always ask for a service when you need it: `BF.service(&"economy") as BFEconomy`. Another module may have replaced it.
Events of a module are listed where it calls `api.events.declare()`.
