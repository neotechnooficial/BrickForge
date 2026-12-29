# Logic

*When this happens, do that.* Boxes and lines, no code. For one switch and one door you do not need this page: use *Opens* on the switch
([how](levels.md#connect-two-objects)).

![A logic graph](../images/logic.webp)

1. **Add node ▾**. A right click on the empty area does the same.
2. The settings of the selected box.
3. **Save**.

This picture is the example below: a gate that needs three things at once.

## Example: two pads and a build pile open a gate
1. **Levels**: place two *Pressure Pads*, a *Build Pile* and a *Door*. Save and press **Logic** at the top.
2. **Add node ▾ → Events → When an Object …**. On the right choose the first pad and the event `activated`.
3. Do the same for the second pad (`activated`) and the pile (`built`).
4. **Add node ▾ → Flow → All Together**. Set *Needed* to 3.
5. Drag from *Then* of every event to one of the inputs 1, 2 and 3.
6. **Add node ▾ → Actions → Tell an Object to …**. Choose the door and `open`. Connect *All Together* to it.
7. **Save**, go back to **Levels** and press **▶ Play**.

| Color | Kind | Question it answers |
|---|---|---|
| Green | Events | when does it start? |
| Yellow | Conditions | which way does it go? |
| Blue | Actions | what happens? |
| Purple | Flow | wait, repeat, all together, only once |

## More ideas
| You want | Boxes |
|---|---|
| A door that closes again after 5 seconds | event → *Tell … open* → *Wait* 5 → *Tell … close* |
| A film when a hero enters a cave | *Trigger Area* `entered` → *Only Once* → *Play Cutscene* |
| Enemies after a build pile | set *Appears* of the enemies to *logic*. Pile `built` → *Tell* the enemies to `spawn` |
| The way out after a boss | boss `defeated` → *Tell* the door to `open` |

## Events and actions of common objects
| Object | Tells you | You can tell it to |
|---|---|---|
| Door, Block | `opened` | `open`, `close` |
| Lever | `turned_on`, `turned_off` | `turn_on`, `turn_off` |
| Pressure Pad | `activated`, `released` | `activate` |
| Build Pile | `built` | `activate` |
| Breakable Object | `destroyed` | `destroy` |
| Terminal, Broken Machine and most others | `activated` | `activate` |
| Trigger Area | `entered`, `exited` | `enable`, `disable` |
| Enemies | `all_defeated` | `spawn`, `defeat_all` |
| Boss | `started`, `phase_changed`, `defeated` | `start`, `stun` |
| Person | `talked`, `arrived` | `follow`, `stay` |
| Vehicle | `entered`, `left`, `destroyed` | `eject`, `repair` |

Every object also knows `show`, `hide`, `enable`, `disable` and `remove`.

## Remember something
Variables keep numbers and yes/no values:
- *level* lasts until the level ends,
- *save* is stored in the saved game,
- *global* lasts until the game is closed.

## Find mistakes
Start a play-test and look at the graph: boxes light up when they run. Select a box and press **Breakpoint** (F9). The game stops there until you press
**Continue**. The panel at the bottom right shows all level variables.

| Problem | Reason |
|---|---|
| Nothing lights up | The event never happens. Is the right object chosen? |
| The event lights up, the action does not | A line is missing, or *Needed* is higher than the number of inputs that were reached |
| It works only once | *Repeats* on *All Together* is off |
