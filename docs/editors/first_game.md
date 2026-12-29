# Your first game, step by step

About one hour, without code. Save on every page before you go on.

1. **New project.** In Godot create an empty project. Copy the folder `addons/brickforge` into its `addons` folder. *Project → Project Settings → Plugins*: enable BrickForge.
   Restart the editor and click **BrickForge** at the top.
2. **Project.** Enter the name of the game. Save.
3. **Characters.** Press *New…* twice. Give one character the ability *Grapple*, the other *Fix*. Mark both as *start unlocked*. Make a third one with *Laser*
   that can be bought: Unlock → *buy*, with a price.
4. **Props.** Build a lamp from five bricks and make it destructible with 200 studs.
5. **Levels.** Press *New…*. Place a floor, *Start*, some of your lamps, a *Build Pile* that opens a *Door*, a *Grapple Point* that leads up to a
   *Collectible*, and *Level End*. **Cast**: choose your first two characters. Press **Check this section**, then **▶ Play**.
6. **Enemies & Bosses.** Copy a boss, change its name and phases, press **▶ Try**. Place a *Boss* in your second level.
7. **Vehicles.** Copy a plane. Place it in your third level together with a *Vehicle Rail*.
8. **World.** Press *New…*. Place a *Level Door* for each level, a *Shop* and a *Person* with a quest. Set it as the start world under *Rules*.
9. **Collectibles & Economy.** *Overview → Check* lists what is missing, for example a red brick that is not placed anywhere.
10. **HUD & Menus.** Choose a theme. Move the hearts. Change the title screen.
11. **Test & Export.** *Validate Project* until there are no errors. Then *Export Game*. Send the folder in `build/` to a friend.

Player two joins at any time with Start on a gamepad.

The example game `game/` shows every step in a finished form. Guides: [levels](levels.md), [characters](characters.md), [props](props.md), [vehicles](vehicles.md),
[enemies](enemies.md), [world](world.md), [story](story.md), [economy](economy.md), [HUD](hud.md), [logic](logic.md), [assets](assets.md), [modules](modules.md), [export](export.md).
