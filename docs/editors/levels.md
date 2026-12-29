# Level Editor

## Your first level in five minutes
1. **New…** and enter a name. You get a floor, a start and an exit.
2. In **Objects**, open *Objects → Breakable Object* and click in the view. Hold Shift to place several.
3. Place a *Door* (Building) and a *Lever* (Switches).
4. Click the lever. Under **Opens**, choose the door from the ▾ list. A green line shows the connection.
5. Press **▶ Play**. Close the game window to continue editing at the same place.

## Modes
- **Objects** — gameplay objects and your props. Drag to move, Alt+drag to lift, R to turn, Ctrl+D to duplicate. Copies keep links among themselves.
- **Bricks** — build with single bricks like in the Prop Creator. *Fill…* builds a block, *Make prop…* turns the selection into a prop.
- **Scenery** — sky, fog, terrain brush and 3D models.

## Tabs on the right
- **Object** — settings of the selected object. Hold the mouse over a name to read what it does.
- **Level** — name, rewards, stud target, camera and music.
- **Objectives** — steps with the same number are active together. Kinds: `core.event`, `core.reach`, `core.collect`.
- **Cast** — story characters of the level or of one section, and who plays in a test.
- **Check** — the Solvability Checker.

## The Solvability Checker
It walks through the level like a player and uses whatever it can reach. It tells you:
- whether the story characters can finish,
- which abilities each collectible needs,
- what nobody can reach, even with all characters,
- whether there are enough studs for the target,
- names and settings that lead nowhere.

It is careful, not perfect. Precise jumps, moving platforms and mini-games are simplified. Always play the level once.

## Testing
*▶ From here* starts in the middle of the view. *Test options*: Free Play, no damage, names and areas. Tests use their own save folder.

**Stud map** shows how many studs lie in each 4 × 4 m field.

## Sky
The lighting preset **sky** is for levels above the clouds. It is bright below the horizon too, so there is no dark ground.
