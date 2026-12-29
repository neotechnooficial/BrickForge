# Objectives, mini-games and game modes

**You make:** a goal ("stay here for 20 seconds"), a small button game, and a level that is a race against time.  
**Files:** `module.json`, `module.gd`, `stay_objective.gd`, `tap_game.gd`, `survival.gd`. The `module.json` is the usual one ([how](README.md#how-to-use-a-page)).

**Try it when it is done:**
1. **Goal:** *Levels → Objectives → Add*. *Kind* `me.stay`, *Target* the name of an object, *Amount* 20.
2. **Button game:** place a *Terminal* and set *Custom Minigame* to `me.tap`.
3. **Race against time:** place *Survival Mode* and some *Enemies* with *Respawn Seconds* 5.

## How it works
## Objective
An objective rule calls `report` with its progress. Levels **and quests** can use it, so this is also how you make a new kind of side quest.

```gdscript
# file: stay_objective.gd
@tool
extends BFObjectiveRule
## Stay near an object. The amount is the number of seconds.

var _clock: float = 0.0


func tick(delta: float) -> void:
	var place: BFLevelObject = level.find_object(data.target)
	if place == null:
		return
	for hero: BFCharacter in level.get_party():
		if hero.get_player() != null and hero.global_position.distance_to(place.global_position) < 4.0:
			_clock += delta
			if _clock >= 1.0:
				_clock -= 1.0
				report.call(1)
			return
```
## Mini-game
Drawn in a 420 × 320 box over the player who plays it. Terminals and finishers can use it.

```gdscript
# file: tap_game.gd
@tool
extends BFMiniGame
## Press jump ten times before the time is over.

var _taps: int = 0
var _time: float = 6.0


func _tick(delta: float) -> void:
	_time -= delta
	if pressed(&"jump"):
		_taps += 1
	if _taps >= 10:
		finish(true)
	elif _time <= 0.0:
		finish(false)
	queue_redraw()


## Used by tests and by the option "skip mini-games".
func solve() -> void:
	finish(true)


func _draw() -> void:
	draw_frame("Tap!")
	draw_text("%d / 10" % _taps, size * 0.5, 48)
```
## Game mode
A mode is an object that a level contains. It listens to events and decides when the level is over.

```gdscript
# file: survival.gd
@tool
extends BFLevelObject
## Defeat as many enemies as possible in the given time.

@export_range(10, 600) var seconds: int = 90

var score: int = 0
var time_left: float = 0.0


func _ready() -> void:
	time_left = seconds
	if level != null and not Engine.is_editor_hint():
		BF.api.events.subscribe(&"enemy_defeated", _on_enemy_defeated)


func _exit_tree() -> void:
	if level != null and not Engine.is_editor_hint():
		BF.api.events.unsubscribe(&"enemy_defeated", _on_enemy_defeated)


func _on_enemy_defeated(_event: BFEvent) -> void:
	score += 1


func _physics_process(delta: float) -> void:
	if level == null or time_left <= 0.0:
		return
	time_left -= delta
	if time_left <= 0.0:
		BFHud.show_message("Time! Score: %d" % score)
		(level as BFLevel).complete()
```
```gdscript
# file: module.gd
@tool
extends BFModule


func _register(api: BFApi) -> void:
	api.registry.register(&"objectives", &"me.stay", preload("stay_objective.gd"))
	api.registry.register(&"minigames", &"me.tap", preload("tap_game.gd"))
	api.objects.register(&"me.survival", "Survival Mode", "Level", preload("survival.gd"))
```
The built-in arena (`core.arcade`) is a larger game mode.
