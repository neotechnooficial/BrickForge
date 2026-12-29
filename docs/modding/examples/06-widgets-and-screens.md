# Widgets and menu screens

**You make:** a combo counter on the right side of the screen, and a menu page with tips.  
**Files:** `module.json`, `module.gd`, `combo_widget.gd`. The `module.json` is the usual one ([how](README.md#how-to-use-a-page)).

**Try it when it is done:**
1. Run a level and hit several times in a row. The number appears by itself.
2. **HUD & Menus → Menu screens → Pause**: add a button with the action `goto:me.tips`.
3. Another button with `tip:Hello!` shows a message.

## How it works
A widget draws itself or builds child nodes. Exported properties appear in the HUD Creator and can follow the game with a binding.

```gdscript
# file: combo_widget.gd
@tool
extends BFWidget
## Big number that jumps when it grows.

@export var value: int = 0
@export var font_size: int = 40
@export var color: Color = Color("ffe95a")


## The animations "on increase" and "on decrease" of the HUD Creator watch this value.
func get_watched_value() -> Variant:
	return value


func _refresh(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	var font: Font = look.font if look.font != null else ThemeDB.fallback_font
	draw_string(font, Vector2(0.0, font_size), "x%d" % value, HORIZONTAL_ALIGNMENT_CENTER, size.x, font_size, color)
```
```gdscript
# file: module.gd
@tool
extends BFModule


func _register(api: BFApi) -> void:
	api.hud.register_widget_script(&"me.combo", preload("combo_widget.gd"))
	# Data for bindings: {combo.count}
	api.hud.register_source(&"combo", _read)
	# Shown at once, without editing the layouts of the game.
	var combo: BFWidgetData = BFWidgetData.make(&"me.combo", "Combo", BFWidgetData.Anchor.RIGHT, Vector2(20.0, 0.0), Vector2(120.0, 60.0))
	combo.bind(&"value", "combo.count").show_if("combo.count")
	api.hud.add_widget(combo, [&"normal", &"boss"] as Array[StringName])

	# A menu screen. Open it with the button action "goto:me.tips".
	var tips: BFScreenData = BFDefaultScreens.screen(&"me.tips", [
		BFDefaultScreens.label("Tips", 80.0, 40),
		BFDefaultScreens.button("Back", "back", 480.0),
	], "Back")
	tips.background_level = &""
	api.hud.register_screen(&"me.tips", tips)


func _start(_api: BFApi) -> void:
	# A new button action: "tip:text".
	(BF.service(&"menus") as BFMenus).register_action("tip", func(argument: String) -> void: BFHud.show_message(argument))


func _read(player_index: int) -> Variant:
	var player: BFPlayer = BF.api.players.get_player(player_index)
	var hero: BFCharacter = player.active_character as BFCharacter if player != null else null
	return {"count": hero.combo if hero != null else 0}
```
