# Project
The settings of the whole game. **Save** writes them; Ctrl+Z undoes a change.

- **Game**: name, players, save slots, HUD theme, credits, defeat rules, hearts or numbers, difficulty, split-screen.
- **Window and Icon**: icon, picture and color while the game starts, size of the window.
- **Controls**: click a key, then press the new key, mouse button, gamepad button or trigger. Escape cancels. Actions added by modules are listed too. Two actions never share a key; they swap. Players can still change controls in the options menu.
- **▶ Run Game** saves and starts the game.

## Friends help each other up
**Game → Rules → Death Mode**: *downed*. A hero without health lies on the ground. A friend holds special next to them, or the partner comes by itself.
After *Downed Seconds* without help it is a normal defeat. The same happens when nobody is left standing.

| Setting | Meaning |
|---|---|
| Downed Seconds | 0 is without a limit: no number over the hero. The player can hold special for 3 seconds to give up |
| Revive Seconds | how long a friend holds special |
| Revive Health | 0.5 is half of the health |
| Helpers Add Up | two friends are twice as fast. Off: always the same pace |
| Revive Drain | how fast the progress is lost when the friend lets go, compared with how fast it grows. 2 is twice as fast, 0 keeps it |

**Example:** hold for 5 seconds, back with half health, no limit, helpers do not add up, progress lost twice as fast:
*Downed Seconds* 0, *Revive Seconds* 5, *Revive Health* 0.5, *Helpers Add Up* off, *Revive Drain* 2.
The key is the one of *Special*. Change it under **Controls**; it then changes for everything special does.

## Partners
*Partner Behavior* is what party characters do without a player: `core.helper` follows and fights, `core.peaceful` never starts a fight,
`core.fierce` runs at enemies far away. A character can have its own on **Characters → Rules**.

## Health in numbers
1. **Game → Rules → Health Style**: *numbers*. The hearts on the HUD become a bar such as "150 / 200".
2. *Points Per Half Heart* converts everything you already made. With 25, a character with 4 hearts has 200.
3. For exact values, set *Health Points* or *Damage Points* on a character, boss, vehicle, power or attack. 0 converts.

## Where are the other settings?
| Setting | Page |
|---|---|
| Studs, prices, names of collectibles, completion weights | Collectibles & Economy |
| Start world, level menu | World → Rules |
| Languages | Story → Languages |
| Features on and off | Modules |
