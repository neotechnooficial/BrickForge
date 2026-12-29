# Enemies & Bosses

Both are made without code. Try them on the spot, then place them in a level.

## Make an enemy
![The enemy page](../images/enemies.webp)

1. **New…** and type a name. Or **Copy…** one that exists.
2. **Look of a character…** copies a figure you already have. The tabs *Figure* and *Body and abilities* change it.
3. **Behavior** decides how it fights. The line below explains the choice.
4. **▶ Try**. Two of them wait on the test course.

| Setting | Meaning |
|---|---|
| Sight | from how far it sees heroes, in meters |
| Attack Pause | seconds between two attacks |
| Windup | the warning before a blow. Longer is easier |

The tab **Reward** has the studs and other things it drops.

### Put it into a level
1. **Levels → Enemies → Enemies**. Click in the view.
2. Choose yours under *Enemy*. *Count* is how many.
3. *Appears*: at the start, when a hero comes near, or when the [Logic](logic.md) page says so.
4. *Waves* sends more when the first ones are gone.

**Example, a fight that opens a door:** place *Enemies* with *Waves* 3 and open the **Logic** page. Add *When an Object …*, choose the
enemies and `all_defeated`. Connect it with *Tell an Object to …*, the door and `open`.

## Make a boss
![The boss page](../images/bosses.webp)

1. **Phases** are the parts of the battle.
2. The bar shows the health from left to right. Click a phase to edit it.
3. **Add phase** splits what is left of the health.
4. **▶ Try** starts the battle.

Step by step:
1. Open the tab **Bosses** and press **New…**. Choose a figure. A height between 2.5 and 4 works well.
2. In the first phase press *Attacks → Add*. Take *Blows* and *Slam*.
   *Warning* is the time players have to react. *Rest Seconds* is when they can strike back.
3. **Vulnerable** decides when the boss can be hurt: always, after an attack, at glowing weak points, or only by things like the **Cannon**.
4. **Add phase** and give it other attacks. Now the battle changes when the health goes down.
5. *Changes* at the start of a phase moves the arena: open doors, bring enemies, move the boss, change the music.
6. **Battle** has the health, what the boss says, and the *Finisher*, a small game for the last blow.
7. **▶ Try**. Too hard? Longer warnings and longer rests.

### Put it into a level
1. **Levels → Enemies → Boss** and choose yours.
2. Open **Logic** and connect its event `defeated` with *Tell an Object to …*, the door and `open`.

Example: *King Rattlebones* in the example game uses only these blocks. For a boss with your own script see [Enemies and bosses](../modding/examples/03-enemies-and-bosses.md).

## Common problems
| Problem | Reason |
|---|---|
| Enemies stand still | They do not see you. A higher *Sight*, or *Appears: near* |
| Enemies fall down | They stand at an edge. Lower *Spread* on the object |
| The boss cannot be hurt | Look at *Vulnerable*. *Only by things* needs a *Cannon* in the level |
| The level does not end after the boss | Connect *defeated*, or place a *Level End* that players can reach |
