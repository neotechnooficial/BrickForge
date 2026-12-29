# Leveling System (`example.leveling`)

Characters earn experience when they defeat enemies. Every few levels their blows get stronger.
A bar at the bottom left shows the progress. Nothing has to be set up.

## Settings
| Name | Default | Meaning |
|---|---|---|
| Default Xp | 10 | experience for an enemy |
| Boss Xp | 200 | experience for a boss |
| First Level Xp | 50 | needed for level 2 |
| Growth | 1.35 | every level needs this many times more |
| Max Level | 20 | |
| Levels Per Damage | 4 | one more half heart of damage every 4 levels |

Enemies in the Level Editor get a new field **Xp Reward**.

## Events
- Listens to: `character_defeated`, `character_damaged`
- Sends: `example.leveling.level_up` {character, level}

## For other modules
- Stats of characters: `character.get_stat(&"level")`, `character.get_stat(&"xp")`
- HUD bindings: `leveling.level`, `leveling.share`, `leveling.xp`, `leveling.next`
- Widget `example.leveling.xp_bar`: place it in the HUD Creator to move it

## Saved data
Section `example.leveling`, version 1: `characters` (character id: experience).
