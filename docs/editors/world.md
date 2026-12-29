# World
Build the place between the levels.

1. **Build → New…** and choose a name. The tools are those of the Level Editor.
2. Place **Level Doors** and choose the level of each one.
3. Place **Travel Points**, a **Shop Counter** and a **Summon Pad**.
4. **Rules → Start World**: choose your world.
5. Big world? Switch on **Is Open World**. **Map** shows which squares are loaded together. Red squares hold very many objects.

## A side quest
1. **Side quests → New…**, then **Add task**. Choose what players do.
2. Write the conversation and the reward.
3. In **Build**, place a **Person** and choose the quest.
4. The line at the bottom says what is missing.

| Task | Kind | Target | Event |
|---|---|---|---|
| Find 3 breads | core.event | `bread_*` | collected |
| Bring the cat home | core.escort | `cat` | `basket` (destination) |
| Win a race | core.race | `town_race` | |
| Defeat 5 enemies | core.defeat | enemy id or empty | |
| Build a fountain | core.event | `fountain` | built |

Things that belong only to the quest go into **Shows**.

## A race
Place a **Race Start** and select it. Look at the next place and press **Race: next gate**. Repeat.
