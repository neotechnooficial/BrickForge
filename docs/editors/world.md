# World

The world is the place between the levels: a town, an island or a spaceship. Players find doors to the levels, a shop, people with quests, vehicles and races.

![The world page](../images/world.webp)

1. **Build** works like the [Levels](levels.md) page.
2. The list has extra objects in the group **World**.
3. The **view**.
4. **Side quests**: tasks from people in the town.
5. **Rules**: where a new game starts.

## Your first town
1. **Build → New…** and type a name.
2. *World → Level Door*: place one for each level and choose the level under *Level Id*.
3. *Collectibles → Shop Counter*: here players buy things.
4. *World → Travel Point*: players who found it can jump there from the map.
5. *Vehicles → Summon Pad*: players choose a vehicle.
6. **Save**. Open **Rules** and choose your town as *Start World*. Save again.

Now a new game begins in your town, and players come back to it after every level. Without a start world the game shows a level menu.

![The town of the example game](../images/game_world.webp)

## A side quest
![Side quests](../images/quests.webp)

1. **Add task** decides what players do.
2. **Conversation**: what the person says at the start, in between and at the end.
3. **Tasks**: the details of every task.
4. **Reward and rules**: studs, a gold brick, a new character.

**Example: three lost breads**
1. In **Build** place three *Quest Items* and name them `bread_a`, `bread_b` and `bread_c`.
2. **Side quests → New…**, name `Lost Breads`. **Add task** and choose *core.event*.
3. *Target* `bread_*`, *Event* `collected`, *Amount* 3. The star means: every name that begins with `bread_`.
4. Add the three names under **Shows**. Then they are only there while the quest runs.
5. Write two lines of conversation and give 2000 studs.
6. In **Build** place a *Person* and choose the quest under *Quest*. **Save** everything and press **▶ Play**.

The line at the bottom says what is missing.

| Task | Kind | Target | Event |
|---|---|---|---|
| Find 3 breads | core.event | `bread_*` | collected |
| Bring the cat home | core.escort | `cat` | `basket` (destination) |
| Win a race | core.race | `town_race` | |
| Defeat 5 enemies | core.defeat | enemy id or empty | |
| Build a fountain | core.event | `fountain` | built |

## A race
1. Place a **Race Start** and select it.
2. Look at the next place and press **Race: next gate**. Repeat until you are around.
3. Set *Laps*, *Time Limit* and the reward on the race start.

## Big worlds
![The map](../images/world_map.webp)

Switch on **Is Open World** on the tab **Level**. Then only the squares near the players are loaded. **Map** shows the squares and how many objects each one has.
The white circle is the view distance. Double-click a place to go there. Red squares hold very many objects: move some of them.

## Common problems
| Problem | Reason |
|---|---|
| The game still starts with the level menu | *Rules → Start World* is empty, or not saved |
| A door stays closed | The level is not unlocked yet. See the [story map](story.md#order-of-the-levels) |
| A person has nothing to say | Choose a quest, or write *Lines* on the person |
