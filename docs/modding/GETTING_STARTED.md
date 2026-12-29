# Your first module

A **module** is a folder with small programs that add something to your game: a power, an object, a number on the screen, another rule.
You need it only when the [editors](../editors/workspace.md) cannot do what you want.

**You should know:** how to open a file in Godot, and what a variable and a function are. The language is GDScript.
New to it? Godot has a good introduction: [Learn GDScript](https://docs.godotengine.org/en/stable/getting_started/scripting/gdscript/index.html).

## What a module looks like
```
modules/
  me.greeter/          the folder name is the id: author.name, lowercase
    module.json        name, version, what it needs
    module.gd          the start: here you register everything
    …                  your other scripts, pictures and sounds
```

## The quick way: the wizard
![The module page](../images/modules.webp)

1. **BrickForge → Modules → New module…** (2). Enter your name and the name of the module. Tick *With a HUD widget* if you want something on the screen.
2. Tick the new module in the list (1) and run the game. It already counts defeated enemies.
3. Open `modules/<you>.<name>/module.gd` in Godot and change something.
4. Its settings are on the right (4). They come from the file `…_settings.gd`.

The module also has a test. Run it from a terminal in the project folder:
`godot --headless -s res://addons/gut/gut_cmdln.gd -gconfig= -gdir=res://modules -ginclude_subdirs -gexit` (needs `addons/gut`).

## By hand
This shows what the parts are for. The module greets every player who joins.

1. Create the folder `modules/me.greeter/`.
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
   | Line | Meaning |
   |---|---|
   | `id` | the same as the folder name |
   | `version` | your version |
   | `api_version` | the BrickForge version it was made for. `^1.0` is 1.0 or newer, but not 2.0 |
   | `entry` | the script that starts first |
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
   - `_register` runs once when the game starts. `api` is the door to everything in BrickForge.
   - `register_section` makes a place in the saved game.
   - `subscribe` says: when a player joins, call my function.
4. Open **BrickForge → Modules**, press **Refresh** and tick the module.
5. Run the game and start a level. The *Output* panel at the bottom of Godot shows `Welcome, player 1!`.

## Next steps
Choose what you want to make. Every page is a small module that works:

| You want | Page |
|---|---|
| a new power | [Abilities](examples/01-abilities.md) |
| a new object for levels | [Interactables](examples/02-interactables.md) |
| something on the screen | [Widgets and menu screens](examples/06-widgets-and-screens.md) |
| other rules | [Services and events](examples/09-services-and-events.md) |
| all of them | [16 examples](examples/README.md) |

## Good to know
- Register things in `_register()`. Use things from other modules in `_start()`.
- Need another module? Add `"depends": ["core.combat@^1.0"]`.
- Use `path("data/file.tres")` for files in your module. Then it works in every project.
- Settings: make a resource with default values and point `settings_schema` to it. Read it with `api.get_module_settings(self)`.
- Declare your own events first: `api.events.declare(&"me.greeter.waved", {&"player": TYPE_OBJECT})`.
- Something does not work? [Common problems](examples/README.md#when-something-does-not-work).
- Full example: `modules/example.hello/`. Every class is explained in Godot: press F1 and search for its name, for example `BFApi`.
