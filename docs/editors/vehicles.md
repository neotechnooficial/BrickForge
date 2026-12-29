# Vehicle Editor

Build a car, plane, boat, walker or spaceship from bricks and drive it.

## Build one
1. **BrickForge → Vehicles → New…**
2. Build it like a [prop](props.md). The green arrow on the ground shows the front.
3. Select one wheel (tyre and rim) and press **Make wheel**. Do this for every wheel.
4. Select the brick the driver sits on and press **Seat here**. A second seat is for player two.
5. Select a cannon and press **Muzzle here**.
6. **Driving → Use values of…** sets good values for a car, bike, walker, plane, spaceship, boat or animal.
7. Press **▶ Test drive**. The course has pillars, ramps, rings and a lake.

The line at the bottom tells you what is missing.

## Special bricks
| Button | Effect |
|---|---|
| Make wheel | rolls, and steers when it is in front |
| Make propeller | spins |
| Make leg | swings while walking |
| Exhaust here | sparks while boosting |

## Weapons
The attack button uses the weapon that works on the target. Tags decide what it can destroy: `explosive` for silver, `laser` for gold.
Weapons without tags break ordinary objects.

## Other models
**Use a prop…** starts with a copy of a prop. **Import…** reads LDraw models. *Custom Scene* uses an imported mesh: add empty nodes
named `seat` and `muzzle` to it.

## More
- *Alternate* is a second vehicle. The swap button changes between both.
- *Grants tags* are abilities the riders have while driving.
- An animal needs no bricks. Set its colors in *Creature*.
- Place a **Vehicle** or **Summon Pad** in a level, or let a section start in a vehicle: Levels → Level → *Vehicle*.
