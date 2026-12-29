# Abilities

**You make:** a power called *Shock Clap* that pushes enemies away and starts machines from a distance.  
**Files:** `module.json`, `module.gd`, `shock_clap.gd`. The `module.json` is the usual one ([how](README.md#how-to-use-a-page)).

**Try it when it is done:**
1. **Characters → Abilities → Powers and weapons → Add ▾** and choose *Shock Clap*. Save.
2. Press **▶ Try**. The special button (K) throws the enemies back.
3. In a level, set *Required* of a *Lever* to `shock`: now only this hero can use it.

## How it works
An ability is a resource. Its exported properties appear in the Character Creator. Override the functions you need:
`on_activate`, `on_hold`, `on_release` or `on_passive_tick`. `ctx` helps with aiming, hits, sounds and effects.

```gdscript
# file: shock_clap.gd
@tool
extends BFAbility
## Pushes everybody away and opens things that need "shock".

@export_range(1.0, 12.0, 0.5) var radius: float = 4.0
@export_range(0, 20) var damage: int = 2


func _init() -> void:
	display_name = "Shock Clap"
	grants_tags = [&"shock"]
	cooldown = 3.0
	input_action = &"special"


func on_activate(ctx: BFAbilityContext) -> void:
	ctx.play_animation(&"cast", 0.4)
	ctx.play_sound(&"zap")
	ctx.shake_camera(0.3)
	ctx.get_vfx().ring(ctx.get_origin(), Color("ffe95a"), radius)
	ctx.area_effect(ctx.get_origin(), radius, damage, [&"shock"])
	for object: BFInteractable in ctx.get_interactables(&"shock", radius):
		object.activate(ctx.character)
```
```gdscript
# file: module.gd
@tool
extends BFModule


func _register(api: BFApi) -> void:
	var tag: BFAbilityTag = BFAbilityTag.make(&"shock", "Shock", Color("ffe95a"), "Starts machines from far away.")
	api.registry.register(&"ability_tags", &"shock", tag)
	api.content.add(&"ability_tags", tag)
	api.registry.register(&"abilities", &"me.shock_clap", preload("shock_clap.gd"))
```
- **Characters → Abilities** now offers *Shock Clap*.
- The tag tells doors, hints and the Solvability Checker what the power can do.
- The widget *Ability Icons* shows icon and cooldown without extra work.
- Larger example: `modules/example.time_freeze`.
