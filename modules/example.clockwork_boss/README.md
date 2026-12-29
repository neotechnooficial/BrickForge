# Clockwork Boss (`example.clockwork_boss`)

A boss battle with rules written in code.

1. **Gears** around the arena protect the boss. Freeze them with the power **Time Freeze** or hit them with **ice**.
2. The players **build a cannon**. Only the cannon hurts the boss now.
3. A **quick mini-game** finishes it.

## How to use it
Place a **Boss** in the Level Editor and choose `clockwork_king`. The gears, the parts and the cannon appear by themselves.
The arena needs a flat floor with the radius of the boss (11 m).

Your own version: copy the boss in the Boss Editor and keep the behavior `example.clockwork_boss`.
Phase 2 must start with the event `clockwork_gears_stopped`.

## Settings
`gears` (3), `gear_damage` (4 half hearts), `cannon_damage` (8 half hearts).

## Logic nodes
- **When Boss Gears Stop**: outputs "Every gear" and "All stopped"
- **Wind Up the Boss**: heals a boss and makes it faster

## Events
- Sends: `example.clockwork_boss.gear_stopped` {boss, left}

## Needs
`example.time_freeze`
