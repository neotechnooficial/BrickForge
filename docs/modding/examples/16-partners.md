# Partners

**You make:** a partner that guards the place where you left it, and healers who help faster.  
**Files:** `module.json`, `module.gd`, `guard_behavior.gd`, `healer_policy.gd`. The `module.json` is the usual one ([how](README.md#how-to-use-a-page)).

**Try it when it is done:**
1. **Project → Game → Partner Behavior**: `me.guard`. Save.
2. Play a level and walk a few meters away. The partner stays and fights only what comes close.

## How it works
Party characters without a player follow a *partner behavior*. Choose it for the whole game in **Project → Game → Partner Behavior**, or for one
character in **Characters → Rules**. Built in: `core.helper`, `core.peaceful` (never starts a fight) and `core.fierce` (runs at enemies far away).
This page adds one that stays where the player left it and only fights what comes close.

```gdscript
# file: guard_behavior.gd
@tool
extends BFPartnerBehavior
## Guards the place where it was left. Comes along when the leader is far away.

const LEASH: float = 12.0

var post: Vector3 = Vector3.INF


func _init() -> void:
	fight_distance = 5.0


func think(leader: BFCharacter, delta: float) -> void:
	if catch_up(leader):
		post = character.global_position
		return
	if post == Vector3.INF or post.distance_to(leader.global_position) > LEASH:
		post = leader.global_position
	var enemy: BFCharacter = find_enemy(fight_distance)
	if enemy != null:
		fight(enemy, delta)
	else:
		walk_to(post, 0.8, delta)


## Never leaves the post for somebody who is far away.
func will_revive(friend: BFCharacter) -> bool:
	return post == Vector3.INF or friend.global_position.distance_to(post) < LEASH
```
```gdscript
# file: healer_policy.gd
@tool
extends BFDeathPolicy
## Healers help three times as fast. The progress is never lost.


func get_revive_speed(character: BFCharacter, helpers: Array[BFCharacter]) -> float:
	var speed: float = super(character, helpers)
	var has_healer: bool = helpers.any(func(helper: BFCharacter) -> bool: return helper.has_tag(&"healer"))
	return speed * 3.0 if has_healer else speed


func get_revive_drain(_character: BFCharacter) -> float:
	return 0.0
```
```gdscript
# file: module.gd
@tool
extends BFModule


func _register(api: BFApi) -> void:
	api.registry.register(&"partner_behaviors", &"me.guard", preload("guard_behavior.gd"))
	api.services.replace(&"death_policy", preload("healer_policy.gd").new())
	api.events.subscribe(&"character_revived", _on_revived)


func _on_revived(event: BFEvent) -> void:
	var helper: BFCharacter = event.data[&"helper"]
	if helper != null:
		helper.heal(2)
```

Write into `character.intent` as if you held the gamepad: `intent.move`, `intent.set_held(&"attack", true)`. It is empty at the start of every frame.

| Function | Does |
|---|---|
| `think` | decides. Runs only when no friend is down, nobody needs a hand and no order is given |
| `follow`, `walk_to`, `fight`, `join`, `catch_up`, `find_enemy` | the usual work |
| `will_revive` | return `false` to leave a friend on the ground |

`level.get_partner_brain()` keeps the shared duties: `order(character, target)` sends a partner somewhere, `help(character, object)` lets it lend a hand.

## Characters who are down
With **Defeat rules: downed** a character lies on the ground until a friend holds special next to it.

| You want | Use |
|---|---|
| Know if a character lies there | `character.is_down()`. `is_alive()` is `false` then |
| Help it up from code | `character.revive(helper)` |
| Forbid it for one hit | cancel `character_downed`; the character is defeated at once |
| Other rules | replace the service `death_policy` and override `goes_down()`, `can_be_rescued()`, `get_downed_seconds()` (`INF` is without a limit), `get_revive_speed()` or `get_revive_drain()` (both per second; 1.0 is the whole bar) |

`character_defeated` comes only when nobody helps in time. Needs BrickForge API 1.1; the time, speed and drain functions need 1.2.

`think()` gets a leader who is down when no player is standing. Check `leader.is_down()` if that matters.
