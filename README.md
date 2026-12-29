# BrickForge

A toolkit for the [Godot](https://godotengine.org) editor to make **classic brick adventure games**: smash things, collect studs, swap between characters,
build, solve puzzles with abilities, and come back later in Free Play with new characters.

You can make a complete game with the editors, without writing code. If you do write code, modules can add or replace almost everything.

![A level of the example game](docs/images/level.png)

## What is inside
| | |
|---|---|
| **Editors** | levels, brick props, characters, vehicles, enemies and bosses, worlds, story, economy, HUD and menus |
| **Logic Graph** | connects events and actions without code |
| **Solvability Checker** | walks through a level like a player and tells you what nobody can reach |
| **Game features** | Story and Free Play, unlockable characters, shop, vehicles, boss fights, quests, local co-op with dynamic split-screen |
| **Modules** | GDScript packages for new powers, enemies, rules, HUD parts and editor pages |
| **Example game** | *Brick Heroes: The Lost Crown*: a town, three levels, 12 heroes, two boss fights |

| Character editor | Character screen |
|---|---|
| ![Character editor](docs/images/editor.png) | ![Character screen](docs/images/characters.png) |

## Try it
You need **Godot 4.8** (the standard version, not .NET).

1. Download or clone this repository.
2. Open the folder in Godot and wait for the import.
3. Press **F5** to play the example game, or click **BrickForge** at the top to open the editors.

Keyboard: WASD to move, Space to jump, J to attack, K for special, Q to swap, Tab for the character screen in Free Play. Gamepads work too.

**In your own project:** copy `addons/brickforge` into the `addons` folder, enable BrickForge under *Project Settings → Plugins* and restart the editor.

## Learn it
| Start here | |
|---|---|
| [Your first game](docs/editors/first_game.md) | step by step, about an hour, no code |
| [The workspace](docs/editors/workspace.md) | every editor page and its guide |
| [Your first module](docs/modding/GETTING_STARTED.md) | the first code, about 15 minutes |
| [Module examples](docs/modding/examples/README.md) | 16 small, complete modules to copy from |

## Tests
```sh
export GODOT="/path/to/godot"
sh tools/run_tests.sh
```
The tests run without a window. Bots play the levels of the example game through real input actions.

## Status
The project is young. Good to know before you use it:
- The automated tests pass on Windows. Exports for Linux and macOS are prepared, but were never started.
- Gamepads and co-op were tested with simulated input, not much with real hardware.
- A module is a program with full access to your computer. Only install modules from people you trust.

## AI usage
This project was made with a lot of help from AI, and you should know that before you use it.

**How it was made.** BrickForge was built with [Claude Code](https://claude.com/claude-code), a coding assistant by Anthropic. The model was Claude Opus 5.6.

| Part | Who |
|---|---|
| What to build, which features come next, how they should look | the project owner |
| Approving plans, trying the results in a real game project, asking for changes | the project owner |
| Code, tests and tutorials | written by the AI |
| Example game: levels, characters, texts, faces and icons (as SVG) | written by the AI |
| Sounds and music | made by a synthesizer in the code, which the AI wrote |
| Brick parts | made by people: the volunteers of the LDraw library. No AI |
| This README | written by the AI |

**How it was checked.** Every change ran through the automated tests, which the AI also wrote. Tests show that things work as intended, not that the intention was
right. Do not assume that a person has read every line. Review the code before you rely on it for something important.

**In your games.** BrickForge itself uses no AI service. It needs no account or key and sends no data anywhere. Words like "partner AI" or "enemy AI" mean ordinary
rules written in GDScript.

## Credits and rights
- **Brick parts:** [LDraw Parts Library](https://www.ldraw.org), CC BY 4.0 (some files also CC BY 2.0). All authors are in
  [`CREDITS.txt`](addons/brickforge/ldraw/CREDITS.txt). Games that use the parts must show these credits. The built-in credits screen does it for you.
- **Tests:** [GUT](https://github.com/bitwes/Gut), MIT license, in `addons/gut`.
- **`icon.svg`:** the Godot icon by Andrea Calabró, CC BY 4.0.
- **BrickForge:** no license has been chosen yet. Until then, all rights are reserved.

BrickForge is not connected to, sponsored or endorsed by the LEGO Group. LEGO® is a trademark of the LEGO Group. The example game contains only original names and
characters. You are responsible for the rights to everything in your own game.
