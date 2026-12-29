# BrickForge

A toolkit for the [Godot](https://godotengine.org) editor to make **classic brick adventure games**: smash things, collect studs, swap between characters,
build, solve puzzles with abilities, and come back later in Free Play with new characters.

> **This project is still growing (beta).** Things can change or break. Ideas, suggestions and bug reports are very welcome:
> open an [issue](https://github.com/neotechnooficial/BrickForge/issues).

You can make a complete game with the editors, without writing code. If you do write code, modules can add or replace almost everything.

![A level of the example game](docs/images/game_level.webp)

## What is inside
| | |
|---|---|
| **Editors** | levels, brick props, characters, vehicles, enemies and bosses, worlds, story, economy, HUD and menus |
| **Logic Graph** | connects events and actions without code |
| **Solvability Checker** | walks through a level like a player and tells you what nobody can reach |
| **Game features** | Story and Free Play, unlockable characters, shop, vehicles, boss fights, quests, local co-op with dynamic split-screen |
| **Modules** | GDScript packages for new powers, enemies, rules, HUD parts and editor pages |
| **Example game** | *Brick Heroes: The Lost Crown*: a town, three levels, 12 heroes, two boss fights |

| Paint a character | Build a town |
|---|---|
| ![Character editor](docs/images/characters_paint.webp) | ![World editor](docs/images/world.webp) |
| **Drive your own vehicles** | **Design the character screen** |
| ![A vehicle in the town](docs/images/game_vehicle.webp) | ![Character screen editor](docs/images/character_screen_left.webp) |

## Try it
You need **Godot 4.8** (the standard version, not .NET).

1. Download or clone this repository.
2. Open the folder in Godot and wait for the import.
3. Press **F5** to play the example game, or click **BrickForge** at the top to open the editors.

Keyboard: WASD to move, Space to jump, J to attack, K for special, Q to swap, E to get out of a vehicle, Tab for the character screen in Free Play. Gamepads work too.

**In your own project:** copy `addons/brickforge` into the `addons` folder, enable BrickForge under *Project Settings → Plugins* and restart the editor.

## Learn it
| Start here | |
|---|---|
| [Start here](docs/editors/START_HERE.md) | installing, the window, all words explained. For people who never used Godot |
| [Your first game](docs/editors/first_game.md) | two heroes and a level with a puzzle, step by step, no code |
| [All tutorials](docs/editors/workspace.md) | one for every editor page, with pictures |
| [Your first module](docs/modding/GETTING_STARTED.md) | the first code |
| [Module examples](docs/modding/examples/README.md) | 16 small, complete modules to copy from |

## Tests
```sh
export GODOT="/path/to/godot"
sh tools/run_tests.sh
```
The tests run without a window. Bots play the levels of the example game through real input actions.

## Status
BrickForge is in **beta** and still growing. New features come often. Good to know before you use it:
- The automated tests pass on Windows. Exports for Linux and macOS are prepared, but were never started.
- Gamepads and co-op were tested with simulated input, not much with real hardware.
- A module is a program with full access to your computer. Only install modules from people you trust.

## Ideas and bugs
Every idea, suggestion and bug report helps. Open an [issue](https://github.com/neotechnooficial/BrickForge/issues) and choose a clear title.

For a bug, please write:
1. what you did, step by step,
2. what you expected and what happened,
3. the red lines from the *Output* panel of Godot, if there are any,
4. your versions of Godot, BrickForge (in `addons/brickforge/plugin.cfg`) and your system.

A picture or a short video helps a lot.

## AI usage
This project was made with a lot of help from AI, and you should know that before you use it.

**How it was made.** BrickForge was built with [Claude Code](https://claude.com/claude-code), a coding assistant by Anthropic. The model was Claude Opus 5.6.

| Part | Who |
|---|---|
| What to build, which features come next, how they should look | the developer |
| Approving plans, trying the results in a real game project, asking for changes | the developer |
| Testing | reinforced and heavily done by the developer, on top of the automated tests |
| Code, automated tests and tutorials | written by the AI |
| Example game: levels, characters, texts, faces and icons (as SVG) | written by the AI |
| Sounds and music | made by a synthesizer in the code, which the AI wrote |
| Brick parts | made by people: the volunteers of the LDraw library. No AI |
| This README | written by the AI |

**How it was checked.** All tests were reinforced and heavily done by the developer, who tried the features in a real game project and sent back what did not work.
Every change also ran through the automated tests, which the AI wrote. Do not assume that a person has read every line. Review the code before you rely on it for something important.

**In your games.** BrickForge itself uses no AI service. It needs no account or key and sends no data anywhere. Words like "partner AI" or "enemy AI" mean ordinary
rules written in GDScript.

## Credits and rights
- **Brick parts:** [LDraw Parts Library](https://www.ldraw.org), CC BY 4.0 (some files also CC BY 2.0). All authors are in
  [`CREDITS.txt`](addons/brickforge/ldraw/CREDITS.txt). Games that use the parts must show these credits. The built-in credits screen does it for you.
- **Tests:** [GUT](https://github.com/bitwes/Gut), MIT license, in `addons/gut`.
- **`icon.svg`:** the Godot icon by Andrea Calabró, CC BY 4.0.
- **BrickForge:** [MIT license](LICENSE). You may use, change and share it, also in games you sell. Keep the copyright notice.
  This covers the engine, the example game and the tutorials. The items above keep their own licenses.

BrickForge is not connected to, sponsored or endorsed by the LEGO Group. LEGO® is a trademark of the LEGO Group. The example game contains only original names and
characters. You are responsible for the rights to everything in your own game.
