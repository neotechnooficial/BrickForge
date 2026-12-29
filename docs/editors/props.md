# Props

A prop is a thing built from bricks: a lamp, a crate, a tree, a statue. Build it once and use it in every level. When you change it, it changes everywhere.

![The prop page](../images/props.webp)

1. The **parts**. Search by name or number. A right click marks a favorite. Colors are below the list.
2. The **table**. Move the mouse over it: the part snaps to studs. Click to place it.
3. **Paint** gives bricks that are already there another color. Alt+click picks a color.
4. The exact **position** of the selected brick.
5. **Behavior**: what the prop does in the game.
6. **Save**.

## Example: a lamp in five bricks
1. Press **New**. Choose *Plate 2 x 2* and a dark color. Click in the middle of the table.
2. Search for `round 1 x 1`, choose yellow and place three of them on top of each other.
3. Choose *Brick 2 x 2*, red, and put it on top.
4. Press **Esc**. Click the red brick and press **Add lamp here**. Now it shines.
5. **Behavior**: choose *Breakable object* and set *Studs* to 200.
6. **Save** and type `Lamp`.

On the page **Levels** the lamp is in the list under *Props*. Smash it to get the studs.

## Keys
| Key | Action |
|---|---|
| R / T / Y | turn, tilt, roll by 90° (with Shift: 15°) |
| Esc | stop placing, select bricks |
| Arrows, Page Up/Down | move the selection |
| Ctrl+C, Ctrl+V, Ctrl+D | copy, paste, duplicate |
| Ctrl+G | keep bricks together |
| F | look at the selection |
| Del | delete |

**Mirror** at the top builds the other side at the same time. *½ stud* and *Free* are finer grids.

## Exact position
Select a brick. Under **Position** (4) are **X**, **Y** and **Z** in meters. Type a number, or use the arrows to move by one stud or one plate.
X and Z are the middle of the selection. Y is its lowest point: 0 is the ground.

| | Meters |
|---|---|
| One stud | 0.4 |
| Height of a brick | 0.48 |
| Height of a plate | 0.16 |

Example: a brick that lies on one brick has Y = 0.48. On two bricks it has 0.96.

## The camera
The button **Free camera** in the corner of every 3D view switches between two cameras. The picture stays where it is.

| | Off | On |
|---|---|---|
| Right mouse button | turns around a point | looks around on the spot |
| Wheel | closer, farther | speed |
| W A S D, Q, E | with the right button held | fly at any time, Shift is faster |

You can build while you fly.

## Draw on bricks
![Drawing a face on a brick](../images/props_draw.webp)

1. Press **✎ Draw**. *Paint* colors a whole brick, *Draw* paints on its surface.
2. Choose pen, line, eraser, bucket or color picker, a color and the width of the pen.
3. **Free camera** helps you to reach every side.

*Mirror* also paints the other side of the blue line. *Remove paint* cleans the selected bricks, or all bricks when none is selected.
Vehicles and the bricks of levels work the same way.

**Example, a face on a pumpkin:** build it from orange bricks. **✎ Draw**, black, and draw the outline of two eyes and a mouth. Fill them with the **Bucket**.

Every painted side costs a little speed, so do not paint hundreds of bricks one by one.

## What the prop does in the game
![Behavior](../images/props_behavior.webp)

1. Open **Behavior**.
2. Choose what it is: *Scenery*, *Breakable object*, *Build pile*, *Lever*, *Terminal* and more. The fields below change with the choice.

These are the values for new copies. In a level, every copy can have its own.

## Doors, wheels and blinking lights
- **Moving parts:** select bricks, then *Moves with → New moving group*. Now they can open like a door or turn like a wheel.
- **Lamps:** *Add lamp here* puts a light into the bricks. Under **Parts & Lights** choose on, blink, flicker or cycle.
- **Traffic light:** three lamps with *cycle* and the shares 0–0.5, 0.5–0.6 and 0.6–1.

## The order of building
Heroes build a *Build pile* brick by brick. Press *End step here* while you build to decide what comes first. The tab **Steps** shows the order.

## Import and export
| File | What happens |
|---|---|
| `.ldr`, `.mpd`, `.dat` | LDraw models become bricks. More parts: **Project** → *Part Sources* |
| `.obj`, `.glb`, `.gltf` | 3D models, for example from Blender. Enter the size in studs, so bricks can connect |
| `.bfprop` | a prop with its own parts, to share between projects |

`.bfprop` files from other people are safe to open: they contain data only.

## Common problems
| Problem | Reason |
|---|---|
| The brick jumps to another place | It snaps to studs. Choose *½ stud* or *Free* at the top |
| I cannot select a brick | Press Esc first, you are still placing |
| The prop is not in the level list | Save it. Then look under *Props* and its category |
| The line at the bottom warns about triangles | Too many round parts. Use simpler bricks for things that appear often |
