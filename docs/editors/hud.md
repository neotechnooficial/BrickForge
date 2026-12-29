# HUD & Menus
Design everything on the screen without code.

- **HUD**: what players see during the game. One layout per situation: normal, vehicle, boss, hub, mini-game.
- **Menu screens**: title, pause, shop, options, results and your own screens.
- **Screen flow**: which button opens which screen.
- **Themes**: fonts, colors, panels and sounds for all screens.

Built-in layouts and screens are templates. *Save* makes a version in `game/hud/` or `game/screens/`. Delete that file to get the template back.

## Working on the canvas
- Click an element. Drag it to move it. Drag the white corner to resize it.
- Arrow keys move by small steps, with Shift by bigger ones. Ctrl+D copies, Del deletes, Ctrl+Z undoes.
- **Anchor** decides which edge an element keeps its distance to. Check 16:9, 4:3, 21:9 and *Split 8:9* in the list at the top.
- **Safe area** shows what some televisions cut off.

## Data
Every property can follow the game. Open **Data**, choose a path next to a property.

| You want | Path |
|---|---|
| Health of the player | `player.health` |
| Health as a part from 0 to 1 | `player.health_share` |
| Health as text, "150 / 200" | `player.health_text`, `boss.health_text` |
| Only while the player is down | Visible if: `player.is_down` |
| Seconds left for a friend | `player.downed_time`, only if `player.has_downed_limit` |
| Giving up, from 0 to 1 | `player.give_up_share` |
| Health of player 2 | `player[2].health` |
| Found minikits | `collectibles[core.minikit].count` |
| Studs inside a text | `Studs: {level.studs|number}` |
| Only during a boss fight | Visible if: `boss.active` |

Formats: `number`, `percent`, `upper`, `time`. `{prompt.jump}` shows the key or button of the player.

## Animations
Choose a ready-made one and a state: *change*, *increase*, *decrease*, *show*, *hide* or *idle*. Press ▶ to see it. Every key can change place, size, turn, color and picture frame.

## Example: shields instead of hearts
1. **HUD → Normal**, click the hearts.
2. **Shape**: *Shield*. Or choose your own picture under **Full**.
3. Save.

When the game counts health in numbers, the hearts become a bar by themselves.

## The stud counter
It shows a spinning stud, the same model as in levels. **Color** changes the stud, **Spin Seconds** is the time for one turn (0 stands still).
Choose a picture under **Icon** to show that instead. **×** brings the stud back.

## Example: another button in the pause menu
1. **Menu screens → Pause → Add → Button**. Change the text to "Shop".
2. **Action**: `goto:shop`.
3. Save. **Screen flow** shows the new line.
