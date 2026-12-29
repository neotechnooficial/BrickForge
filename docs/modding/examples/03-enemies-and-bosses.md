# Enemies and bosses

**You make:** an enemy that throws things and runs away, and a boss that can only be hurt by shots at first.  
**Files:** `module.json`, `module.gd`, `coward.gd`, `mirror_boss.gd`. The `module.json` is the usual one ([how](README.md#how-to-use-a-page)).

**Try it when it is done:**
1. **Enemies & Bosses → Enemies → New…**, set *Behavior* to `me.coward` and press **▶ Try**. Walk up to it: it runs.
2. **Bosses**: copy a boss with two phases and choose `me.mirror` as its behavior. Blows do nothing until the second phase.

## How it works
## Enemy AI
`think()` runs every frame. `walk_to`, `circle`, `warn`, `strike` and `shoot` do the usual work. Values such as speed and hearts stay in the enemy
definition, so one behavior serves many enemies.

```gdscript
# file: coward.gd
@tool
extends BFEnemyBehavior
## Throws from far away and runs when a hero comes close.


func think(delta: float) -> void:
	if target == null:
		idle(delta)
		return
	pause -= delta
	if windup >= 0.0:
		look_at_target()
		if is_ready_to_strike(delta):
			shoot(target.global_position + Vector3.UP)
			pause = def.attack_pause
	elif get_gap() < 4.0:
		walk_to(character.global_position * 2.0 - target.global_position, 0.2, delta, 1.3)
	elif pause <= 0.0 and can_see_target():
		warn()
	else:
		circle(delta, 7.0)
```
## Boss battles
Most bosses need no code: the Boss Editor combines phases and attacks. For special rules extend `BFBlockBossBehavior`, which keeps those attacks,
or `BFBossBehavior`, which starts empty. The boss bar, the arena and the finisher work in both cases.

```gdscript
# file: mirror_boss.gd
@tool
extends BFBlockBossBehavior
## Only shots hurt it in the first phase.


func phase_started(index: int, phase: BFBossPhase) -> void:
	super(index, phase)
	if index == 1:
		BFHud.show_message("The mirror is broken!")


func accepts_hit(hit: BFHit) -> bool:
	return hit.is_projectile or boss.phase_index > 0
```
```gdscript
# file: module.gd
@tool
extends BFModule


func _register(api: BFApi) -> void:
	api.registry.register(&"enemy_behaviors", &"me.coward", preload("coward.gd"))
	api.registry.register(&"boss_behaviors", &"me.mirror", preload("mirror_boss.gd"))
```
Choose the behavior in **Enemies & Bosses**. Larger example: `modules/example.clockwork_boss`.
