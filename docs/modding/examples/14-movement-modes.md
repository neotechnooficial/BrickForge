# Movement modes

**You make:** a hero that rolls as a ball while guard is held.  
**Files:** `module.json`, `module.gd`, `ball_mode.gd`. The `module.json` is the usual one ([how](README.md#how-to-use-a-page)).

**Try it when it is done:**
1. **Characters → Rules → Move Modes → Add ▾ → Ball**. Save and press **▶ Try**.
2. Hold Shift (guard) and steer.

## How it works
A movement mode is a way of moving that a character brings along. It works like an ability: a resource with its own settings.
While it runs, the classic movement rests.

```gdscript
# file: ball_mode.gd
@tool
extends BFMoveMode
## Rolls as a ball while guard is held. Fast, but hard to steer.

@export_range(5.0, 30.0, 0.5) var speed: float = 13.0


func _init() -> void:
	id = &"ball"
	display_name = "Ball"
	grants_tags = [&"tiny"]


func can_start(ctx: BFAbilityContext) -> bool:
	return ctx.character.is_on_floor() and ctx.character.intent.is_held(&"guard")


func on_enter(ctx: BFAbilityContext) -> void:
	ctx.play_sound(&"swing")


func on_move(ctx: BFAbilityContext, delta: float) -> bool:
	steer(ctx.character, speed, 18.0, delta)
	ctx.character.velocity.y -= get_gravity() * delta
	ctx.character.move_and_slide()
	return ctx.character.intent.is_held(&"guard")


func on_exit(ctx: BFAbilityContext) -> void:
	ctx.get_vfx().sparkle(ctx.get_origin(), Color.WHITE)
```
```gdscript
# file: module.gd
@tool
extends BFModule


func _register(api: BFApi) -> void:
	api.registry.register(&"move_modes", &"me.ball", preload("ball_mode.gd"))
```
In **Characters → Rules**, *Move Modes → Add ▾* now offers *Ball*. *Wall Run* is there from the start: hold jump next to a wall.

| Function | When |
|---|---|
| `can_start` | every frame while the character walks or falls. The first mode that says yes takes over |
| `on_enter`, `on_exit` | once at the beginning and the end. `on_exit` always runs |
| `on_move` | every physics frame. Return `false` to go back to the classic movement |

Good to know:
- A stun, a defeat, a vehicle, being carried and mini-games end a mode. `can_start` is asked again afterwards.
- `pose` chooses how the figure looks. `can_fight` allows blows, blocking and dodging. Powers always work.
- `grants_tags` count all the time, not only while the mode runs. Doors, hints and the **Check** tab use them.
- Let an ability start a mode: `ctx.character.start_move_mode(BallMode.new())`. `stop_move_mode()` ends it.
- Enemies can have modes too. They use the same character definition.
- Ladders, swinging poles and swimming start from the classic movement, so end your mode first.
- To change the classic movement for everybody, replace the service `movement` ([page 9](09-services-and-events.md)).
- Needs BrickForge API 1.1.
