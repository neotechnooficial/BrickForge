# Enemies & Bosses

## Make an enemy
1. **BrickForge → Enemies & Bosses → Enemies → New…**
2. **Look of a character…** copies a figure, or use the tabs *Figure* and *Body and abilities*.
3. *Fighting → Behavior* decides how it fights. The line below explains it.
4. Press **▶ Try**. Two of them wait on the test course.
5. In **Levels**, place the object **Enemies** and choose it. *Appears* is start, near or logic. *Waves* sends more.

## Make a boss without code
1. **Bosses → New…** and choose a figure. A height between 2.5 and 4 works well.
2. *Phases* shows the health from left to right. **Add phase** splits what is left.
3. In each phase, add attacks. They run in order or at random. *Warning* is the time players have to react; *rest* is when they can strike back.
4. *Vulnerable* decides when the boss can be hurt: always, after an attack, at glowing weak points, or only by things like the **Cannon**.
5. *Changes* moves the arena: open doors, spawn enemies, move the boss, change the music.
6. *Battle* has the health, lines and the *Finisher*, a mini-game for the last blow.
7. Press **▶ Try**.
8. Place the object **Boss** in a level. Connect *defeated* in the Logic Graph, for example to open the way out.

Example: "King Rattlebones" uses only attack blocks. For a boss with your own script see [Enemies and bosses](../modding/examples/03-enemies-and-bosses.md).
