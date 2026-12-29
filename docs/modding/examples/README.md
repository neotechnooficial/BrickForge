# Module examples

Each page is a complete small module. `tests/integration/test_doc_examples.gd` installs every page and loads it, so the code always works.

| Page | You learn to make |
|---|---|
| [Abilities](01-abilities.md) | powers with effects, input and HUD |
| [Interactables](02-interactables.md) | objects that need an ability |
| [Enemies and bosses](03-enemies-and-bosses.md) | enemy AI and boss battles in code |
| [Objectives, mini-games and modes](04-objectives-and-modes.md) | goals, quest types, puzzles, game modes |
| [Collectibles, currencies and extras](05-collectibles-and-extras.md) | things to find, buy and switch on |
| [Widgets and menu screens](06-widgets-and-screens.md) | HUD parts and menus |
| [Logic nodes](07-logic-nodes.md) | new nodes for the Logic Graph |
| [Editor extensions](08-editor-extensions.md) | pages, properties, rules and checks |
| [Services and events](09-services-and-events.md) | other game rules |
| [Saving](10-saving.md) | data in the save file, with versions |
| [Assets](11-assets.md) | files inside the module |
| [Reuse](12-reuse.md) | one module in many projects |
| [Controls](13-controls.md) | own actions on keys, mouse and gamepad |
| [Movement modes](14-movement-modes.md) | rolling, wall running and other ways to move |
| [Health](15-health.md) | another way to count health |
| [Partners](16-partners.md) | what characters without a player do, and friends who are down |

Larger examples: `modules/example.leveling`, `modules/example.time_freeze` and `modules/example.clockwork_boss`.

## How to use a page
1. **BrickForge → Modules → New module…** writes the folder with a `module.json` for you. Or make `modules/me.<name>/` by hand
   ([how](../GETTING_STARTED.md#by-hand)).
2. Every code block begins with its file name, for example `# file: gong.gd`. Put the block into a file with this name in the folder.
   The block `module.gd` replaces the one from the wizard.
3. **Modules → Refresh**, then tick the module.
4. Follow *Try it when it is done* on the page.
5. Change one number or color in the code, save and look what happens. This is the fastest way to learn.

## When something does not work
| Problem | What to do |
|---|---|
| The module is not in the list | Folder name and `id` in `module.json` must be the same. Press **Refresh** |
| **Status** shows an error | The *Output* panel at the bottom of Godot names the file and the line |
| "Identifier not found" | A file is missing, or its name differs from the first line of the block |
| Indentation errors | GDScript wants tabs. Copy the block as it is |
| The editor still shows the old version | *Project → Reload Current Project* |
| A new object, power or page is missing | Every script the editor uses begins with `@tool` |
