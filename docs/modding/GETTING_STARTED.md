# Your first module in 15 minutes

## The quick way: the wizard
1. **BrickForge → Modules → New module…** Enter your name and the name of the module. Choose *HUD widget* if you want something on the screen.
2. Tick the new module and run the game. It already counts defeated enemies.
3. Open `modules/<you>.<name>/module.gd` and change it.
4. Run its test: `godot --headless -s res://addons/gut/gut_cmdln.gd -gconfig= -gdir=res://modules -ginclude_subdirs -gexit`

## By hand
This shows what the parts are for.


1. Create the folder `modules/me.greeter/`. The folder name is the module id: `author.name`, lowercase.
2. Add `module.json`:
   ```json
   {
     "id": "me.greeter",
     "name": "Greeter",
     "version": "1.0.0",
     "api_version": "^1.0",
     "entry": "module.gd"
   }
   ```
3. Add `module.gd`:
   ```gdscript
   extends BFModule

   func _register(api: BFApi) -> void:
   	api.save.register_section(&"me.greeter", 1, {"visits": 0})
   	api.events.subscribe(&"player_joined", _on_player_joined)

   func _on_player_joined(event: BFEvent) -> void:
   	var player: BFPlayer = event.data[&"player"]
   	BFLog.info(manifest.id, "Welcome, player %d!" % (player.index + 1))
   ```
4. Open **BrickForge → Modules**, press **Refresh** and switch the module on.
5. Run the game.

## Good to know
- Register things in `_register()`. Use things from other modules in `_start()`.
- Need another module? Add `"depends": ["core.combat@^1.0"]`.
- Use `path("data/file.tres")` for files in your module. Then it works in every project.
- Settings: make a resource with default values and point `settings_schema` to it. Read it with `api.get_module_settings(self)`.
- Declare your own events first: `api.events.declare(&"me.greeter.waved", {&"player": TYPE_OBJECT})`.
- One page for every kind of extension: [examples](examples/README.md).
- Full example: `modules/example.hello/`. Every class is explained in Godot: press F1 and search for its name, for example `BFApi`.
