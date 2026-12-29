# Logic page

Connect events with actions. Example: two pads and a build pile open a gate.

1. Open a level in **Levels** and press **Logic**.
2. Right-click → *Events → When an Object …* three times. Choose the objects and their events.
3. Add *Flow → All Together* and set *Needed* to 3. Connect the events to its inputs.
4. Add *Actions → Tell an Object to …*, choose the gate and `open`. Connect *All Together* to it.

| Color | Kind |
|---|---|
| Green | Events start something |
| Yellow | Conditions choose a way |
| Blue | Actions do something |
| Purple | Flow: wait, repeat, all together |

Variables: *level* lasts until the level ends, *save* is stored in the save game, *global* lasts until the game is closed.

## Finding mistakes
Start a play-test. Nodes light up when they run. Select a node and press **Breakpoint** (F9): the game stops there until you press **Continue**.
The panel at the bottom right shows all level variables.
