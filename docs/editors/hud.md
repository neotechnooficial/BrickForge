# HUD & Menus

Design everything on the screen without code: hearts and counters, menus, colors and the character screen.

| Tab | What it is for |
|---|---|
| **HUD** | what players see while playing. One layout per situation: normal, vehicle, boss, hub, mini-game |
| **Menu screens** | title, pause, shop, options, results and your own screens |
| **Screen flow** | which button opens which screen |
| **Themes** | fonts, colors, panels and sounds of all screens |
| **Character screen** | the screen where players choose a hero |

Built-in layouts and screens are templates. **Save** makes a version in `game/hud/` or `game/screens/`. Delete that file to get the template back.

## Change the HUD
![The HUD editor](../images/hud.webp)

1. The **layouts**. *Normal* is the one players see most.
2. The **elements** of the layout.
3. The **canvas**. Click an element and drag it. Drag the white corner to resize it.
4. **Element**: place, size, color, picture.
5. **Data**: what the element shows.
6. **Add ▾** adds a new element.

Arrow keys move by small steps, with Shift by bigger ones. Ctrl+D copies, Del deletes, Ctrl+Z undoes.

- **Anchor** decides which edge an element keeps its distance to. Check 16:9, 4:3, 21:9 and *Split 8:9* in the list at the top.
- **Safe area** shows what some televisions cut off.

### Example: shields instead of hearts
1. **HUD → Normal**, click the hearts.
2. **Shape**: *Shield*. Or choose your own picture under **Full**.
3. Save.

When the game counts health in numbers, the hearts become a bar by themselves.

### The stud counter
It shows a spinning stud, the same model as in levels. **Color** changes the stud, **Spin Seconds** is the time for one turn (0 stands still).
Choose a picture under **Icon** to show that instead. **×** brings the stud back.

### The hint for leaving a vehicle
The layout *Vehicle* has the element *Get Out* at the bottom left. Move it or change its look like any other. If you have an own layout from an older version,
the hint is added by itself. Add your own element with `player.leave_vehicle_text` and yours is used instead.

## The character screen
![The character screen editor](../images/character_screen.webp)

Players open this screen in Free Play with *Choose character* (Tab). Here you design it.

1. Open the tab **Character screen**.
2. The **preview** is the real screen with the characters of your game. Click an icon to select it.
3. The **settings**. The preview changes at once.
4. **Save**. *Reset to default* brings the classic look back.

| Setting | What it does |
|---|---|
| Details | where the large picture, name and abilities are: top, bottom, left or right |
| Title | a text at the top, such as "Choose your hero". Empty shows none |
| Icon Size, Columns | how large the icons are and how many stand in a row. 0 columns chooses by itself |
| Show Studs, Picture, Name, Buttons | switches these parts on and off |
| Abilities | *full* with explanation, only the *names*, or *none* |
| Icon Shape, Icon Gap, Selected Scale | round, rounded or square; the space between; how large the selected one grows |
| Sort By | the group, the name, or unlocked ones first |
| First Characters | these always come first, in this order |
| For Sale Icon, Locked Icon | padlock, dark shape, or something else for heroes the player does not own |
| Ask Before Buying | ask once more before studs are spent |
| Background, Background Picture | a color or your own picture |
| Own Colors | use other colors than the theme |

**Example: a blue screen with the details on the left**

![Another design](../images/character_screen_left.webp)

1. *Details*: Left. *Title*: `Choose your hero`.
2. *Columns*: 4. *Icon Shape*: Rounded.
3. *Background*: dark blue. **Save**.

Where are characters sold? That is a setting of the [economy](economy.md#where-players-buy-characters).
The ring colors belong to the theme: *Icon Border* on the tab **Themes**.

## Menu screens
![Menu screens](../images/menu_screens.webp)

1. Open **Menu screens**.
2. Choose a screen.
3. Change it on the canvas, as with the HUD.

**Example: a shop button in the pause menu**
1. **Menu screens → Pause → Add ▾ → Button**. Change the text to "Shop".
2. **Action**: `goto:shop`.
3. Save. **Screen flow** shows the new line.

![Screen flow](../images/screen_flow.webp)

In **Screen flow** you can also drag from a button to a screen. Right click removes a line, double-click opens the screen.

## Themes
![Themes](../images/themes.webp)

1. Open **Themes** and choose one.
2. **Copy…** makes your own from it.
3. **Use this theme in the game**.

Change fonts, colors, round corners and sounds. The preview shows a menu with your choices.

## Show data
Every setting of an element can follow the game. Open **Data** and choose a path next to a property.

| You want | Path |
|---|---|
| Health of the player | `player.health` |
| Health as a part from 0 to 1 | `player.health_share` |
| Health as text, "150 / 200" | `player.health_text`, `boss.health_text` |
| Only while the player is down | Visible if: `player.is_down` |
| Seconds left for a friend | `player.downed_time`, only if `player.has_downed_limit` |
| Giving up, from 0 to 1 | `player.give_up_share` |
| Only while driving | Visible if: `player.can_leave_vehicle` |
| Health of player 2 | `player[2].health` |
| Found minikits | `collectibles[core.minikit].count` |
| Studs inside a text | `Studs: {level.studs|number}` |
| Only during a boss fight | Visible if: `boss.active` |

Formats: `number`, `percent`, `upper`, `time`. `{prompt.jump}` shows the key or button of the player.

## Animations
Choose a ready-made one and a state: *change*, *increase*, *decrease*, *show*, *hide* or *idle*. Press ▶ to see it. Every key can change place, size, turn,
color and picture frame.

## Common problems
| Problem | Reason |
|---|---|
| My change is not in the game | You changed another layout. In a vehicle, *Vehicle* is shown, in a boss fight *Boss* |
| An element is cut off on another screen | Choose the nearest edge or corner as *Anchor* |
| The character screen does not open | It is for Free Play. In Story Mode, Q changes the hero |
