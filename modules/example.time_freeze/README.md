# Time Freeze (`example.time_freeze`)

A new power. Enemies, moving platforms and Clock Gates around the character stand still for some seconds.

## How to use it
1. **Characters → Abilities → Add**: choose **Time Freeze**. Radius, seconds and color can be changed.
2. **Levels → Abilities → Clock Gate**: it opens only while it is frozen. **Stays Open** keeps it open.

Bosses are not frozen unless **Affects Bosses** is on.

## Events
- Sends: `example.time_freeze.frozen` {character, position, radius, seconds}

## For other modules
Every level object with a property `time_group` can be frozen. While it is frozen, the group is `example.time_freeze.frozen`.
Multiply your time with `BF.api.time.scaled_delta(time_group, delta)` and it works.

## Limits
Enemy vehicles and shots in the air are not frozen.
