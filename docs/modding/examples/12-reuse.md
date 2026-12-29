# Reuse in other projects

A module that follows these rules works in every project. `tools/fresh_project_test.sh` proves it for the example modules.

1. **No project paths.** Use `path("data/x.tres")` and relative `preload()`. Never write `res://game/…` or `res://modules/…` in code.
2. **Unique ids.** Start ids, events and save sections with your module id.
3. **Say what you need.** List other modules in `depends`, with a version.
4. **Ask before you use content of the game.** It can be missing:

```gdscript
# file: module.gd
@tool
extends BFModule


func _start(api: BFApi) -> void:
	# Other modules are ready in _start().
	if api.content.has_item(&"characters", &"knight"):
		BFLog.info(manifest.id, "The knight is in this game.")
	if api.services.has(&"quests"):
		api.events.subscribe(&"quest_finished", _on_quest_finished)


func _on_quest_finished(event: BFEvent) -> void:
	BFLog.info(manifest.id, "Finished %s" % event.data[&"id"])
```
5. **Settings instead of edits.** Values that a project may want to change belong in the settings resource (`settings_schema`).
   The project stores its own values in `game_config.tres`, so an update of the module does not overwrite them.

## Share it
**Modules → Export** writes a zip. **Add to library** keeps it on this computer for your other projects. In the other project choose
**Install from zip** or **Library**, read the result of the scan, and switch the module on.
