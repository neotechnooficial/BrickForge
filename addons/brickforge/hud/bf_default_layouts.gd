@tool
class_name BFDefaultLayouts
extends RefCounted
## Built-in layouts. The HUD Creator uses them as templates.


const CONTEXTS: Array[StringName] = [&"normal", &"vehicle", &"boss", &"hub", &"mini_game"]


## Ready-made themes.
static func make_themes() -> Array[BFHudTheme]:
	var classic: BFHudTheme = BFHudTheme.new()
	classic.id = &"classic"
	var result: Array[BFHudTheme] = [classic]
	for entry: Array in [
		[&"parchment", "Parchment", "fbf0d2", "2a1c0e", 5, "e0962e", "5a3e22", "c79a54", "8c4a1c", 4],
		[&"night", "Night", "dfe8ff", "05070f", 5, "58c7ff", "10162a", "24365e", "3c8dff", 14],
		[&"candy", "Candy", "ffffff", "6a2050", 7, "ffe04a", "b0467e", "ff6fae", "38c6c0", 24],
		[&"steel", "Steel", "f0f4f8", "14181c", 5, "ff9a2a", "2a3138", "4a5662", "ff7a1a", 0],
	]:
		var look: BFHudTheme = BFHudTheme.new()
		look.id = entry[0]
		look.display_name = entry[1]
		look.text_color = Color(str(entry[2]))
		look.button_text_color = Color("3a2a18") if look.id == &"parchment" else look.text_color
		look.outline_color = Color(str(entry[3]))
		look.outline_size = entry[4]
		look.accent = Color(str(entry[5]))
		look.panel_color = Color(Color(str(entry[6])), 0.92)
		look.button_color = Color(str(entry[7]))
		look.button_focus_color = Color(str(entry[8]))
		look.corner_radius = entry[9]
		result.append(look)
	return result


## Shows how to get out of a vehicle.
static func make_leave_prompt() -> BFWidgetData:
	var prompt: BFWidgetData = BFWidgetData.make(&"core.prompt", "Get Out", BFWidgetData.Anchor.BOTTOM_LEFT, Vector2(20, 20), Vector2(200, 32), {&"action": &"leave_vehicle"})
	return prompt.bind(&"text", "player.leave_vehicle_text").show_if("player.can_leave_vehicle")


static func make_hud(context: StringName) -> BFHudLayout:
	var layout: BFHudLayout = BFHudLayout.new()
	layout.id = StringName("hud_" + String(context))
	layout.context = context
	layout.display_name = String(context).capitalize()
	var at: Dictionary = BFWidgetData.Anchor
	var portrait: BFWidgetData = BFWidgetData.make(&"core.portrait", "Portrait", at.TOP_LEFT, Vector2(16, 14), Vector2(72, 72))
	portrait.bind(&"value", "player.id").bind(&"skin", "player.skin").bind(&"hair", "player.hair").bind(&"picture", "player.portrait")
	portrait.animations = [BFWidgetAnimation.pop("change")]
	var hearts: BFWidgetData = BFWidgetData.make(&"core.hearts", "Hearts", at.TOP_LEFT, Vector2(98, 18), Vector2(160, 28))
	hearts.bind(&"value", "player.health").bind(&"maximum", "player.max_health")
	hearts.animations = [BFWidgetAnimation.pop("decrease", 1.25)]
	var studs: BFWidgetData = BFWidgetData.make(&"core.stud_counter", "Studs", at.TOP_LEFT, Vector2(98, 50), Vector2(200, 34))
	studs.bind(&"value", "level.studs")
	studs.animations = [BFWidgetAnimation.pop("increase", 1.06, 0.12)]
	var meter: BFWidgetData = BFWidgetData.make(&"core.bar", "Stud Meter", at.TOP, Vector2(0, 14), Vector2(260, 18))
	meter.bind(&"value", "level.stud_meter").show_if("level.stud_target > 0")
	var minikits: BFWidgetData = BFWidgetData.make(&"core.collectible_counter", "Minikits", at.TOP_LEFT, Vector2(98, 88), Vector2(110, 32), {&"collectible": &"core.minikit"})
	minikits.show_if("collectibles[core.minikit].total > 0")
	minikits.animations = [BFWidgetAnimation.pop("increase", 1.5, 0.5)]
	var objective: BFWidgetData = BFWidgetData.make(&"core.label", "Objective", at.TOP, Vector2(0, 38), Vector2(560, 44), {
		&"text": "{level.objective}", &"align": "center", &"font_size": 18,
	})
	var message: BFWidgetData = BFWidgetData.make(&"core.message", "Message", at.BOTTOM, Vector2(0, 142), Vector2(760, 80))
	var boss_name: BFWidgetData = BFWidgetData.make(&"core.label", "Boss Name", at.BOTTOM, Vector2(0, 40), Vector2(520, 28), {&"text": "{boss.name}", &"align": "center", &"font_size": 20})
	boss_name.show_if("boss.active")
	var boss_bar: BFWidgetData = BFWidgetData.make(&"core.bar", "Boss Health", at.BOTTOM, Vector2(0, 16), Vector2(520, 22), {&"color": Color("e8344a")})
	boss_bar.bind(&"value", "boss.share").bind(&"pips", "boss.pips").show_if("boss.active")
	boss_bar.animations = [BFWidgetAnimation.pop("decrease", 1.05, 0.15)]
	var arena: BFWidgetData = BFWidgetData.make(&"core.label", "Arena", at.TOP, Vector2(0, 76), Vector2(560, 40), {
		&"text": "{arena.score_1}  :  {arena.score_2}    {arena.time|time}", &"align": "center", &"font_size": 28,
	})
	arena.show_if("arena.active")
	var subtitle: BFWidgetData = BFWidgetData.make(&"core.subtitle", "Subtitle", at.BOTTOM, Vector2(0, 74), Vector2(820, 64))
	var race: BFWidgetData = BFWidgetData.make(&"core.label", "Race", at.TOP, Vector2(0, 112), Vector2(560, 40), {
		&"text": "{race.gate} / {race.gates}    {race.left|time}", &"align": "center", &"font_size": 28,
	})
	race.show_if("race.active")
	layout.widgets = [race, arena, portrait, hearts, studs, meter, minikits, objective, message, boss_name, boss_bar, subtitle]
	match context:
		&"vehicle":
			layout.widgets.append(BFWidgetData.make(&"core.label", "Vehicle", at.TOP_LEFT, Vector2(98, 88), Vector2(240, 26), {&"text": "{player.vehicle}", &"font_size": 18}))
			minikits.offset.y = 118.0
			layout.widgets.append(make_leave_prompt())
			layout.widgets.append(BFWidgetData.make(&"core.compass", "Compass", at.TOP_RIGHT, Vector2(60, 16), Vector2(110, 48)))
		&"hub":
			layout.widgets.erase(meter)
			layout.widgets.erase(minikits)
			studs.bindings[&"value"] = "game.studs"
			layout.widgets.append(BFWidgetData.make(&"core.label", "Gold Bricks", at.TOP_LEFT, Vector2(98, 88), Vector2(260, 28), {
				&"text": "{collectibles[core.gold_brick].plural}: {game.gold_bricks}", &"font_size": 18,
			}))
			layout.widgets.append(BFWidgetData.make(&"core.minimap", "Map", at.TOP_RIGHT, Vector2(16, 16), Vector2(150, 150)))
		&"mini_game":
			layout.widgets = [message, subtitle]
	return layout
