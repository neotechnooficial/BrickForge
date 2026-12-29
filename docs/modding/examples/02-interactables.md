# Interactables

**You make:** a gong that opens a door after three strikes.  
**Files:** `module.json`, `module.gd`, `gong.gd`. The `module.json` is the usual one ([how](README.md#how-to-use-a-page)).

**Try it when it is done:**
1. **Levels**: the group *Interactables* has a *Gong*. Place it, and a *Door*.
2. Choose the door under *Opens* of the gong.
3. Press **▶ Play** and use the gong three times with the special button (K).

## How it works
Extend `BFInteractable` for things players use, or `BFLevelObject` for everything else. Exported properties appear in the Level Editor.
`required` decides which ability tags are needed. `opens` and `reveals` work without code.

```gdscript
# file: gong.gd
@tool
extends BFInteractable
## A gong. Strike it several times.

@export_range(1, 10) var strikes: int = 3

var _count: int = 0


func _ready() -> void:
	show_body(Vector3(1.2, 1.6, 0.3), Color("d9a520"))


func _on_begin(character: BFCharacter) -> void:
	_count += 1
	BFVfx.get_default().ring(global_position + Vector3.UP, Color("ffe95a"), 1.5)
	send(&"struck", {&"count": _count, &"character": character})
	if _count == strikes:
		activate(character)


func get_logic_events() -> Array[StringName]:
	return super() + ([&"struck"] as Array[StringName])


## For the Solvability Checker. Common things such as required and opens are known already.
func describe_for_solver(info: BFSolveInfo) -> void:
	info.events.append(&"struck")
```
```gdscript
# file: module.gd
@tool
extends BFModule


func _register(api: BFApi) -> void:
	api.objects.register(&"me.gong", "Gong", "Interactables", preload("gong.gd"))
```
The gong is now in the object list of the Level Editor, and the Logic Graph can wait for *struck* and *activated*.
