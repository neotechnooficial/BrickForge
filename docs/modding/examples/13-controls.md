# Controls

**You make:** a new button, *Hook*, on the right mouse button and the right trigger, and a power that uses it.  
**Files:** `module.json`, `module.gd`, `hook.gd`. The `module.json` is the usual one ([how](README.md#how-to-use-a-page)).

**Try it when it is done:**
1. **Project → Controls**: the new action *Hook* is in the list.
2. **Characters → Abilities → Add ▾ → Hook**. Save and press **▶ Try**.
3. Press the right mouse button. The hero jumps forward.

## How it works
A game or module can add its own actions. They work with keys, **mouse buttons**, gamepad buttons and triggers.

```gdscript
# file: module.gd
@tool
extends BFModule


func _register(api: BFApi) -> void:
	api.input.register_action(&"hook", api.input.mouse(MOUSE_BUTTON_RIGHT), BFInputBindings.TRIGGER_RIGHT, "Hook")
	api.registry.register(&"abilities", &"me.hook", preload("hook.gd"))
```
```gdscript
# file: hook.gd
@tool
extends BFAbility
## Jumps forward. It has its own button.

@export var speed: float = 14.0


func _init() -> void:
	display_name = "Hook"
	input_action = &"hook"
	cooldown = 0.5


func on_activate(ctx: BFAbilityContext) -> void:
	ctx.character.velocity += ctx.character.facing * speed
	ctx.play_sound(&"swing")
```
You get all this without more code:
- Every player has a private copy. A keyboard player uses the mouse, a gamepad player the trigger.
- The options screen lists *Hook* and lets players change it. The **Project** page changes the default of your game.
- Texts can show the button: `Press {prompt.hook}`.
- The field *Input Action* of every ability offers `hook`.

Good to know:
- `register_action(id, key, gamepad button, name)`. Leave the gamepad button out, or use `KEY_NONE`, when there is none.
- A name with a dot, such as `me.hook`, avoids conflicts between modules. Its prompt needs brackets: `{prompt[me.hook]}`.
- For things that are not abilities, ask the player: `player.is_just_pressed(&"hook")`, or the character: `character.intent.is_pressed(&"hook")`.
  Prefer the intent: it is empty while a wheel or menu is open, and AI characters can use it too.
- Only buttons can be added. Aiming with the mouse is not part of this.
- Needs BrickForge API 1.1. Write `"api_version": "^1.1"` in `module.json`.
