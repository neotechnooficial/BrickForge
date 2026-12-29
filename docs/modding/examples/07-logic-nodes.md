# Logic nodes

**You make:** two boxes for the [Logic](../../editors/logic.md) page: a dice, and an event for "enough studs collected".  
**Files:** `module.json`, `module.gd`, `dice_node.gd`, `when_level_up.gd`. The `module.json` is the usual one ([how](README.md#how-to-use-a-page)).

**Try it when it is done:**
1. Open the logic of a level. **Add node ▾ → Events → When Studs Were Collected** and set *Studs* to 500.
2. **Add node ▾ → Flow → Dice**. Connect both.
3. Connect *Lucky* and *Unlucky* with two *Show Message* boxes and play.

## How it works
A node has inputs and outputs. `_run()` is called when a signal arrives, and `go()` sends it on. Exported properties appear in the graph.

```gdscript
# file: dice_node.gd
@tool
extends BFLogicNode
## Sends the signal to one of two outputs.

@export_range(0.0, 1.0, 0.05) var chance: float = 0.5


func get_outputs() -> PackedStringArray:
	return ["Lucky", "Unlucky"]


func describe() -> String:
	return "%d%% lucky" % roundi(chance * 100.0)


func _run(_input: int, data: Dictionary) -> void:
	go(0 if randf() < chance else 1, data)
```
An event node has no input. It listens to the game and starts the graph.

```gdscript
# file: when_level_up.gd
@tool
extends BFLogicNode
## Starts when the players have collected many studs.

@export var studs: int = 1000

var _sum: int = 0


func get_inputs() -> PackedStringArray:
	return []


func _start() -> void:
	listen(&"studs_collected", _on_studs)


func _on_studs(event: BFEvent) -> void:
	var before: int = _sum
	_sum += int(event.data[&"value"])
	if before < studs and _sum >= studs:
		go(0, event.data)
```
```gdscript
# file: module.gd
@tool
extends BFModule


func _register(api: BFApi) -> void:
	api.logic.register_node(&"me.dice", "Dice", "Flow", preload("dice_node.gd"))
	api.logic.register_node(&"me.many_studs", "When Studs Were Collected", "Events", preload("when_level_up.gd"))
```
`listen()` ends by itself when the level closes.
