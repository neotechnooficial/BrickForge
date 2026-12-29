# Your first game

You make two heroes and a level with a small puzzle, then play it. No code. Do the steps in order and **save** on every page.

**You need:** a project with BrickForge switched on. [Start here](START_HERE.md) shows how. An empty project is best, because then nothing is in your way.

What you will have at the end:
- **Mia**, who can climb with a grapple hook, and **Rex**, who can fix machines.
- A level with a big gate. Rex repairs a machine to open it.
- A minikit on a tower that only Mia can reach.
- Studs, a finish and a result screen.

## 1. Name the game
1. Click **BrickForge** at the top, then the page **Project**.
2. Type the name of your game under *Game Name*.
3. Press **Save**.

## 2. Make two heroes
![The character page](../images/characters.webp)

1. Open the page **Characters**. Press **New…** in the list (1), type `Mia` and confirm.
2. She stands on the stage (2). Under **Figure** (3) choose colors and hair. *Surprise me* gives a random look.
3. Open the tab **Abilities**. Under *Powers and weapons* press **Add ▾** and choose *Grapple hook*.
4. Press **Save** (4).
5. Press **New…** again and type `Rex`. Give him another look.
6. **Abilities**: under *Can do* click **Fix**. It lights up. **Save**.

Want to try a hero? Press **▶ Try** (5). Close the game window to come back.

## 3. Make the level
![The level page](../images/levels.webp)

1. Open the page **Levels**. Press **New…** and type `My First Level`.
   You get a green floor, a blue *Level Start* and a *Level End* at the far side. Mia and Rex are the heroes, because they are the first two characters.
2. Look around: hold the **right mouse button** and move the mouse. The wheel goes closer and farther.

How to place something: click it in the list on the left (1), then click on the floor in the view (2). Press **Esc** when you have enough.
Then click the thing in the view. Its settings are on the right under **Object** (4). There you can type the exact position.

### The gate
1. In the list open **Building**, choose **Door** and click on the floor.
2. Click the door. Type these numbers on the right:

| Setting | X | Y | Z |
|---|---|---|---|
| Position | 0 | 0 | -4 |
| Size | 24 | 4 | 0.4 |
| Move Offset | 0 | -4 | 0 |

The door is now a wall over the whole floor. *Move Offset* is how far it moves when it opens: 4 meters down, as high as it is.

> **Good to know:** heroes jump and pull themselves up to about 3 meters. A wall that nobody may climb needs 4 meters.

### The machine that opens the gate
![Connecting two objects](../images/levels_link.webp)

1. Open **Abilities** in the list, choose **Broken Machine** and place it. Position: 4, 0, 0.
2. Click it (2). Scroll down on the right to **Opens** (1). Press **Add ▾** and choose your door (3).
   A thin green line now connects both.

*Required* already says `fix`. Only a hero with this ability can repair it, and that is Rex.

### The tower and the minikit
1. **Building → Block**. Position -7, 0, 2. Size 4, 5, 4. This is the tower.
2. **Abilities → Grapple Point**. Position -7, 5.5, 4.4. It hangs at the front edge of the tower.
3. **Collectibles → Collectible**. Position -7, 5, 2. It stands on top. Its kind is already *minikit*.

### Something to smash
1. **Objects → Breakable Object**. Hold **Shift** and click six times on the floor between the start and the gate.
2. Click one of them and set *Studs* to 200. Do this for all six.

### Goals
Open the tab **Level** on the right. Set *Stud Target* to 1000 and *Minikit Total* to 1. **Save** (5).

## 4. Check it
![The checker](../images/levels_check.webp)

Open the tab **Check** (1). The tabs do not fit? Use the small arrows next to them. Press **Check this section** (2).
It walks through the level like a player. You should read:
- ✔ *The story can be finished*
- 1,200 studs, which is more than the target of 1,000
- the collectible under *In Story Mode*

| It says | Reason |
|---|---|
| The story cannot be finished | Is the door chosen under *Opens* of the machine? Does Rex have *Fix*? Are both heroes in the tab **Cast**? |
| The minikit cannot be reached | Is the grapple point at the right place? Does Mia have the *Grapple hook*? |
| Not enough studs | Give the breakable objects more studs, or choose a lower target |

## 5. Play
Press **▶ Play** (6 in the picture of the level page).

| Key | Gamepad | |
|---|---|---|
| W A S D | stick | walk |
| Space | A / Cross | jump |
| J | X / Square | smash |
| K | B / Circle | special: grapple, fix, build, talk |
| Q | Y / Triangle | change to the other hero |

1. Smash the objects and collect the studs.
2. As Mia, stand in front of the tower and press **K**. She flies up to the minikit.
3. Press **Q** to become Rex. Stand at the machine and hold **K** until it is repaired. The gate goes down.
4. Walk to the finish. The result screen shows what you found.

**You made a level.** Close the window. Change something and play again.

## 6. Make it a real game
Go on in this order. Each step has its own tutorial.

| Step | Try this | Tutorial |
|---|---|---|
| Decorate | build a lamp from five bricks and put it next to the gate | [Props](props.md) |
| Fight | place *Enemies* between the start and the gate | [Enemies & Bosses](enemies.md) |
| Drive | copy a car and place it as *Vehicle* | [Vehicles](vehicles.md) |
| A new hero | make a third hero with *Laser* who costs 5,000 studs | [Characters](characters.md#how-players-get-a-character) |
| A town | make a world with a door to every level and a shop | [World](world.md) |
| Your own look | choose a theme, move the hearts, design the character screen | [HUD & Menus](hud.md) |
| Give it away | check everything and export the game | [Test & Export](export.md) |

The example game in the folder `game/` shows all of this in a finished form. Open its levels and look how they are made.
Player two joins at any time with **Start** on a gamepad.
