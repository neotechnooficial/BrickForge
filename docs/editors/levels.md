# Levels

Here you build the places where players run, jump, fight and solve puzzles. First level ever? [Your first game](first_game.md) makes one step by step.

![The level page](../images/levels.webp)

1. The **list of objects** and your props. Type in the search field to find something.
2. The **view**. Here you place and move things.
3. The **modes**: Objects, Bricks and Scenery.
4. The **tabs** with settings. The small arrows show the tabs that do not fit.
5. **Save**.
6. **▶ Play** tests the level from the start. **▶ From here** starts in the middle of the view.

## Place, move, turn
| You want to | Do this |
|---|---|
| Place something | click it in the list, then click in the view |
| Place several | hold Shift while you click |
| Stop placing | Esc |
| Move | drag it. Alt+drag lifts it |
| Move exactly | type numbers under *Position* on the right |
| Turn | R |
| Copy | Ctrl+D. Copies keep the links among themselves |
| Delete | Del |
| Look around | hold the right mouse button. Wheel: closer, farther |
| Fly through the level | **Free camera**, then W A S D, Q and E ([how](props.md#the-camera)) |
| Look at the selected thing | F |

The menu *1 stud* is the grid. *Free* lets you place things anywhere.

## Which object for what?
| Group | Objects | For example |
|---|---|---|
| **Building** | Block, Door, Ability Door, Prop | floors, walls, gates |
| **Switches** | Lever, Pressure Pad, Target, Push Block, Carried Item, Item Slot | open a door |
| **Abilities** | Grapple Point, Terminal, Broken Machine, Lift Object, Dig Spot, Hero Panel … | puzzles that need a certain hero |
| **Objects** | Breakable Object, Build Pile | smash for studs, build a bridge |
| **Building Puzzles** | Multi-Build, Master Build, Timed Instructions, Crafting Station | bigger things to build |
| **Movement** | Ladder, Climbing Wall, Swing Pole, Zip Line | ways up and across |
| **Collectibles** | Collectible, Studs, Character in Peril, Gold Brick Door | rewards |
| **Enemies** | Enemies, Boss, Cannon | fights |
| **Vehicles** | Vehicle, Summon Pad, Vehicle Rail | driving and flying |
| **Areas** | Water, Hazard, Kill Zone, Trigger Area, Camera Zone, Music Area | invisible boxes that do something |
| **Level** | Level Start, Level End, Checkpoint, Arena Battle | the frame of the level |

## Connect two objects
![A machine that opens a door](../images/levels_link.webp)

1. Click the switch and find **Opens** on the right. Choose the door there.
2. This is the switch. A lever, a build pile or a pad works the same way.
3. The door. The thin line shows the connection.

- **Opens** opens or starts something. **Reveals** makes something appear.
- **Required** is the ability a hero needs. Empty means everybody.
- Several switches for one door, waiting, counting? That is the [Logic](logic.md) page.

> A door that you make higher also needs a larger *Move Offset*. A door 4 meters high needs Y = -4, or a part of it stays in the way.
> Heroes pull themselves up to about 3 meters. Make walls 4 meters high when nobody may climb them.

## Build with bricks
![Brick mode](../images/levels_bricks.webp)

1. Switch to **Bricks**.
2. Choose a part and a color, then click in the view.
3. **Fill…** builds a whole block, for example a wall: 12 studs wide, 9 plates high, 1 stud deep.
4. **Make prop…** turns the selected bricks into a prop that you can use again. *Select* first, then drag a box around them.
5. **Free camera** lets you fly while you build.

*✎ Draw* [paints on the bricks](props.md#draw-on-bricks).

## Hills, sky and models
Switch to **Scenery**. There you choose the light, sky and fog, paint hills with the terrain brush and place 3D models.
The light *sky* is for levels above the clouds: it is bright below the horizon too.

A model from Blender: export it as `.glb`, copy it into the project folder and choose **Place a model…**. Switch on *Make Collision* if heroes should
stand on it.

## The tabs
| Tab | What is there |
|---|---|
| **Object** | settings of the selected object |
| **Level** | name, stud target, minikits, rewards, camera, music, cutscenes |
| **Objectives** | what players have to do, shown on the screen. Steps with the same number are active together |
| **Cast** | the heroes of Story Mode, and who plays in a test |
| **Check** | the checker, see below |

Kinds of objectives: `core.event` (something happens, such as a pile is built), `core.reach` (go to a place), `core.collect` (find a number of things).

## Can the level be finished?
![The checker](../images/levels_check.webp)

1. Open the tab **Check**.
2. Press **Check this section**. It walks through the level like a player and uses whatever it can reach.

It tells you:
- whether the story heroes can finish,
- which abilities each collectible needs,
- what nobody can reach, even with all characters,
- whether there are enough studs for the target,
- names and settings that lead nowhere.

It is careful, not perfect. Precise jumps, moving platforms and mini-games are simplified. Always play the level once yourself.

**Stud map** at the top shows how many studs lie in each 4 × 4 m field.

## Several sections
Open the menu *Section A* and choose **Add section…**. Sections are played one after another, with a loading screen between them. Every section needs a *Level Start* and a
*Level End*. Good levels have two or three.

## Common problems
| Problem | Reason |
|---|---|
| The heroes fall into nothing | There is no floor under the *Level Start* |
| Nobody can use an object | Look at *Required*. No hero in **Cast** has this ability |
| The Level End does nothing | *Needs Objectives* is on and an objective is still open |
| Studs or minikits are missing at the end | Compare the tab **Level** with the numbers in the line at the bottom |
| A test always starts in Story Mode | *Test options ▾ → Free Play* |

Tests use their own save folder. Your saved games stay as they are.
