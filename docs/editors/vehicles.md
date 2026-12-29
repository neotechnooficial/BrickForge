# Vehicles

Build a car, plane, boat, walker or spaceship from bricks and drive it. Horses and other animals are vehicles too.

![The vehicle page](../images/vehicles.webp)

1. The **list** of vehicles.
2. The **view**. The green arrow on the ground shows the front. The blue boxes are the seats and other special places.
3. **Make wheel** turns the selected bricks into a wheel.
4. **Seat here** puts the driver on the selected brick.
5. **Driving**: speed, turning, hearts.
6. **▶ Test drive** starts a course with pillars, ramps, rings and a lake.

## The quick way: change one that exists
1. Click *Rattle Racer* and press **Copy…**. Type a name. (An empty project has no vehicles. Go to the next chapter.)
2. **Paint**: choose a color and click the bricks.
3. **Driving**: set *Max Speed* to 22.
4. **Save** and **▶ Test drive**.

## Build a car
1. **New…** and type a name.
2. Build it like a [prop](props.md). Start with a plate of 4 × 8 studs and put four wheels at its sides.
3. Select one wheel: tyre and rim together. Press **Make wheel** (3). Do this for every wheel, one by one.
4. Select the brick the driver sits on and press **Seat here** (4). A second seat is for player two.
5. **Driving → Use values of… → Car**.
6. **Save** and **▶ Test drive**.

The line at the bottom tells you what is missing. **✎ Draw**, **Free camera** and the exact X, Y, Z position work as in
[Props](props.md#exact-position).

| Button | Effect |
|---|---|
| Make wheel | rolls, and steers when it is in front |
| Make propeller | spins |
| Make leg | swings while walking |
| Seat here | a place for one hero |
| Muzzle here | shots leave from this brick |
| Exhaust here | sparks while boosting |

**Use values of…** has good values for car, bike, walker, plane, spaceship, boat and animal.

## Put it into a level
| You want | Do this |
|---|---|
| A car that waits for a driver | **Levels → Vehicles → Vehicle**, choose yours under *Vehicle* |
| Players choose one | **Summon Pad** |
| The whole section is a flight | **Levels → Level → This section → Vehicle**: the heroes start in it |
| A flight along a path, like a film | add a **Vehicle Rail** |

## Driving
![Driving in the town](../images/game_vehicle.webp)

| Key | Gamepad | |
|---|---|---|
| W A S D | stick | steer |
| K, next to it | B / Circle | get in |
| **E** | **D-pad down** | **get out** |
| J | X / Square | shoot |
| Space | A / Cross | jump or fly up |

- The screen shows *Get out* with the right button. Up in the air it says *Land to get out*: planes have to land first.
- Change the button on **Project → Controls**, *Leave Vehicle*.
- The hint is part of the HUD layout *Vehicle*. Move it or change its text on [HUD & Menus](hud.md).
- *Can Leave* on the object **Vehicle** is off? Then players stay inside, for example in a chase.

## Weapons
Select the brick of a cannon and press **Muzzle here**. Then add a weapon under **Weapons**: *Blaster*, *Missiles*, *Laser*, *Flame thrower* or *Ice cannon*. The attack button uses the weapon that works on the target.
Tags decide what it can destroy: `explosive` for silver, `laser` for gold. Weapons without tags break ordinary objects.

## Other models
**Use a prop…** starts with a copy of a prop. **Import…** reads LDraw models. *Custom Scene* uses a 3D model: add empty nodes named `seat` and `muzzle`
to it.

## More
- *Alternate* is a second vehicle. The swap button changes between both, for example a car that becomes a plane.
- *Grants Tags* are abilities the riders have while driving.
- An animal needs no bricks. Set its colors in *Creature*.
- **Unlock** decides how players get the vehicle, as with [characters](characters.md#how-players-get-a-character).

## Common problems
| Problem | Reason |
|---|---|
| It drives backwards | The green arrow is the front. Select everything (Ctrl+A) and turn it with R |
| The wheels do not turn | Each wheel must be its own group. Select one wheel, **Make wheel**, then the next |
| It slides too much | A higher *Grip* |
| Nobody can get in | No seat, or the seat is inside other bricks |
