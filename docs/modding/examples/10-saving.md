# Saving

**You make:** a diary in the saved game that counts how often each level was finished.  
**Files:** `module.json`, `module.gd`. The `module.json` is the usual one ([how](README.md#how-to-use-a-page)).

**Try it when it is done:**
1. Run the game, finish a level and quit.
2. In Godot: *Project → Open User Data Folder*. Open the save file with a text editor and search for `me.diary`.

## How it works
A module owns one or more sections of the save file. The kernel writes them with the game and fills in missing keys.
Raise the version when the shape of the data changes, and convert old saves in the migrate function.

```gdscript
# file: module.gd
@tool
extends BFModule

const SECTION: StringName = &"me.diary"

var _api: BFApi


func _register(api: BFApi) -> void:
	_api = api
	api.save.register_section(SECTION, 2, {"levels": {}}, _migrate)
	api.events.subscribe(&"level_completed", _on_level_completed)


## Version 1 stored a list of ids. Version 2 counts how often a level was finished.
func _migrate(from_version: int, data: Dictionary) -> Dictionary:
	if from_version < 2:
		var levels: Dictionary = {}
		for id: Variant in data.get("finished", []):
			levels[str(id)] = 1
		return {"levels": levels}
	return data


func _on_level_completed(event: BFEvent) -> void:
	var levels: Dictionary = _api.save.get_section(SECTION)["levels"]
	var id: String = str(event.data[&"id"])
	levels[id] = int(levels.get(id, 0)) + 1
```
- Saves are JSON. Use numbers, texts, lists and dictionaries. Whole numbers may come back as decimals, so write `int(value)`.
- Store ids, never resources or nodes.
- A save made with a module still loads when the module is off. Its section is kept.
