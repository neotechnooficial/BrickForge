# Project

The settings of the whole game: its name, rules, window and controls.

![Project page](../images/workspace.webp)

1. The list of pages.
2. The settings of the tab **Game**. Hold the mouse over a name to read what it does.
3. **Save** writes them. Ctrl+Z undoes a change.
4. **▶ Run Game** saves and starts the game from the title screen.

| Tab | What is there |
|---|---|
| **Game** | name, players, save slots, HUD theme, credits, rules for defeat, hearts or numbers, difficulty, split-screen |
| **Window and Icon** | icon, picture and color while the game starts, size of the window |
| **Controls** | the keys and buttons players start with |

## Change a key
![Controls](../images/controls.webp)

1. Open **Controls**.
2. Click the key you want to change. Then press the new key, mouse button, gamepad button or trigger. Escape cancels.
3. **Reset to defaults** brings all keys back. Press **Save**.

- Two actions never share a key. If the new key was used already, both actions swap.
- Actions of modules are in the list too.
- *Leave Vehicle* is E, or down on the D-pad. While driving, the screen shows this button at the bottom left.
- Players can still change the controls in the options menu.

Added a feature that brings its own key, but the key was taken? BrickForge then chooses a free one and shows it here.

## What happens when a hero has no hearts left
**Game → Rules → Death Mode**:

| Choice | What happens |
|---|---|
| Classic | the hero breaks apart, loses some studs and comes back |
| Lives | the same, but every defeat costs one of the *Lives*. Without lives the section starts again |
| Downed | the hero lies on the ground. A friend holds special next to them, or the partner comes by itself |

The settings of *Downed*:

| Setting | Meaning |
|---|---|
| Downed Seconds | how long a friend has time. 0 is without a limit: no number over the hero, and holding special for 3 seconds gives up |
| Revive Seconds | how long a friend holds special |
| Revive Health | 0.5 is half of the health |
| Helpers Add Up | two friends are twice as fast. Off: always the same pace |
| Revive Drain | how fast the progress is lost when the friend lets go. 2 is twice as fast as it grows, 0 keeps it |

After *Downed Seconds* without help it is a normal defeat. The same happens when nobody is left standing.

**Example:** hold for 5 seconds, back with half health, no limit, progress lost twice as fast:
*Downed Seconds* 0, *Revive Seconds* 5, *Revive Health* 0.5, *Helpers Add Up* off, *Revive Drain* 2.

## Partners
*Partner Behavior* is what the other heroes do when nobody plays them:
- `core.helper` follows and fights
- `core.peaceful` never starts a fight
- `core.fierce` runs at enemies far away

A character can have its own: **Characters → Rules**.

## Health in numbers instead of hearts
1. **Game → Rules → Health Style**: *numbers*. The hearts become a bar such as "150 / 200".
2. *Points Per Half Heart* converts everything you already made. With 25, a hero with 4 hearts has 200.
3. For exact values, set *Health Points* or *Damage Points* on a character, boss, vehicle, power or attack. 0 converts.

## Where are the other settings?
| Setting | Page |
|---|---|
| Prices, studs, names of collectibles, where characters are sold | [Collectibles & Economy](economy.md) |
| Look of the character screen | [HUD & Menus](hud.md#the-character-screen) |
| The place where a new game begins | [World](world.md) → Rules |
| Languages | [Story](story.md) → Languages |
| Features on and off | [Modules](modules.md) |
