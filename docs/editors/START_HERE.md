# Start here

BrickForge is a toolkit inside the **Godot** editor. You use it to make brick adventure games: heroes smash things, collect studs, build, solve puzzles
with their abilities, and come back later with new characters. You need no programming for any page in this folder.

![A level while playing](../images/game_level.webp)

## What you need
- A computer with Windows. Linux and macOS should work too, but were not tested.
- **Godot 4.8**, the standard version (not .NET). It is free: [godotengine.org](https://godotengine.org/download).
- Optional: a gamepad for a second player.

New to Godot? Godot is the program that runs everything. A **project** is a folder with all files of one game. You only need three things from Godot itself:
opening a project, the row of buttons at the top of the window, and F5 to play.

## Way 1: look at the example game
This is the best first step. You see finished levels and can change them.

1. Download this repository and unpack it.
2. Start Godot. Press **Import**, choose the file `project.godot` in the folder, then **Import & Edit**.
3. Wait until the progress bar is gone. The first time takes a few minutes.
4. Press **F5**. The game *Brick Heroes: The Lost Crown* starts.
5. Close the game. Click **BrickForge** at the top of the editor.

## Way 2: your own empty project
1. In Godot press **Create**, choose a name and an empty folder.
2. Close the project. Copy the folder `addons/brickforge` into your project, so that the file `addons/brickforge/plugin.cfg` exists there.
3. Open the project and wait for the import.
4. *Project → Project Settings → Plugins*: tick **Enable** next to BrickForge.
5. *Project → Reload Current Project*. Now **BrickForge** is at the top of the window.

Do not copy the folder while the project is open. The same is true for updates: close Godot, delete the old `addons/brickforge`, copy the new one.

## The window
![The workspace](../images/workspace.webp)

1. The **pages**. Each page is one tool, from levels to the finished game.
2. The **settings**. Hold the mouse over a name to read what it does.
3. **Save**. Every page has its own. A star `*` next to the name means: not saved yet.
4. **Run Game** starts your game from the beginning.

In all tutorials the orange numbers in a picture belong to the numbers in the list below it.

## Words you will see
| Word | Meaning |
|---|---|
| **Stud** | the money of the game. Also the round knob on a brick |
| **Brick, plate** | a brick is 0.48 m high, a plate 0.16 m. One stud is 0.4 m wide |
| **Prop** | a thing built from bricks: a lamp, a crate, a tree |
| **Object** | something that does a job in a level: a door, a lever, an enemy |
| **Ability** | what a hero can do, such as *Grapple* or *Fix*. Objects can ask for one |
| **Section** | a part of a level. Between two sections there is a loading screen |
| **Story Mode** | the first time a level is played, with fixed heroes |
| **Free Play** | playing it again with every hero you own |
| **Minikit** | a hidden thing, usually ten in a level |
| **Gold brick, red brick** | rewards. Gold bricks open places, red bricks unlock extras |
| **HUD** | hearts, studs and texts on the screen while playing |
| **Module** | a package with new features, made by you or somebody else |
| **X, Y, Z** | a place in the level: X is left and right, Y is up, Z is front and back. Smaller Z is farther away |

## Where to go next
1. [Your first game](first_game.md): two heroes and a level with a puzzle, in small steps.
2. [Levels](levels.md), [Characters](characters.md) and [Props](props.md): the three pages you will use most.
3. [All pages](workspace.md): the list of every tutorial.

## When something does not work
| Problem | What to do |
|---|---|
| There is no **BrickForge** button at the top | Enable the plugin (way 2, step 4) and reload the project |
| Red errors right after copying the folder | *Project → Reload Current Project*. Godot has to learn the new files once |
| A page is empty in a new project | That is normal. Press **New…** on it |
| A change is not in the game | Press **Save** on that page. Then start the game again |
| The game starts with a wrong level | Press **▶ Play** on the **Levels** page to test the level you are editing |
| You broke something | Ctrl+Z on the same page, as often as you like |
| Everything is slow in one level | Fewer painted bricks and fewer single bricks. Turn groups of bricks into [props](props.md) |

Still stuck? Open an issue on the GitHub page of this project. Write what you did, what you expected and what happened. A picture helps a lot.
