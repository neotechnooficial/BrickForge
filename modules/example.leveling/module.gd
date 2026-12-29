@tool
extends BFModule
## Experience, levels and stronger blows.

const SECTION: StringName = &"example.leveling"
const BONUS: StringName = &"leveling_bonus"

var settings: ExampleLevelingSettings

var _api: BFApi


func _register(api: BFApi) -> void:
	_api = api
	settings = api.get_module_settings(self) as ExampleLevelingSettings
	api.save.register_section(SECTION, 1, {"characters": {}})
	api.characters.add_stat(&"level", 1)
	api.characters.add_stat(&"xp", 0)
	# A new field on every enemy of the Level Editor.
	api.objects.add_property(&"BFEnemySpawn", &"xp_reward", settings.default_xp)
	api.events.declare(&"example.leveling.level_up", {&"character": TYPE_OBJECT, &"level": TYPE_INT})
	api.events.subscribe(&"character_defeated", _on_character_defeated)
	api.events.subscribe(&"character_damaged", _on_character_damaged, 10)
	api.hud.register_source(&"leveling", read_hud)
	api.hud.register_widget_script(&"example.leveling.xp_bar", preload("hud/xp_bar.gd"))
	api.hud.add_widget(BFWidgetData.make(&"example.leveling.xp_bar", "Experience", BFWidgetData.Anchor.BOTTOM_LEFT, Vector2(16.0, 16.0), Vector2(190.0, 34.0)), [&"normal", &"boss", &"hub"] as Array[StringName])


## Experience belongs to the character, no matter who plays it.
func get_xp(character_id: StringName) -> int:
	return int((_api.save.get_section(SECTION).get("characters", {}) as Dictionary).get(String(character_id), 0))


func get_level(character_id: StringName) -> int:
	return settings.level_for_xp(get_xp(character_id))


func add_xp(character: BFCharacter, amount: int) -> void:
	var before: int = get_level(character.def.id)
	var xp: int = get_xp(character.def.id) + maxi(amount, 0)
	(_api.save.get_section(SECTION)["characters"] as Dictionary)[String(character.def.id)] = xp
	var level: int = get_level(character.def.id)
	character.set_stat(&"xp", xp)
	character.set_stat(&"level", level)
	if level > before:
		BFVfx.get_default().ring(character.global_position, Color("ffe95a"), 2.5, 0.8)
		BFVfx.get_default().sparkle(character.global_position + Vector3.UP, Color("ffe95a"), 24)
		BFAudio.get_default().play_at(&"build_done", character.global_position, 1.3)
		_api.events.emit(&"example.leveling.level_up", {&"character": character, &"level": level})


func _on_character_defeated(event: BFEvent) -> void:
	var enemy: BFCharacter = event.data[&"character"]
	var hit: BFHit = event.data[&"hit"]
	if enemy.team != &"enemy" or hit == null or not is_instance_valid(hit.source) or hit.source.team != &"hero":
		return
	var reward: int = settings.boss_xp if enemy.time_group == &"bosses" else settings.default_xp
	add_xp(hit.source, int(enemy.get_meta(&"xp_reward", reward)))


func _on_character_damaged(event: BFEvent) -> void:
	var target: BFCharacter = event.data[&"character"]
	var hit: BFHit = event.data[&"hit"]
	# An explosion is one hit for many targets, so the bonus is added only once.
	if target.team != &"enemy" or not is_instance_valid(hit.source) or hit.source.team != &"hero" or hit.amount <= 0 or hit.has_meta(BONUS):
		return
	hit.set_meta(BONUS, true)
	hit.amount += settings.get_bonus_damage(get_level(hit.source.def.id))


## Bindings: leveling.level, leveling.share, leveling.xp, leveling.next
func read_hud(player_index: int) -> Variant:
	var player: BFPlayer = _api.players.get_player(player_index)
	var id: StringName = &""
	if player != null and is_instance_valid(player.active_character):
		id = (player.active_character as BFCharacter).def.id
	var level: int = get_level(id)
	var start: int = settings.xp_for_level(level)
	var next: int = settings.xp_for_level(level + 1)
	var share: float = 1.0 if level >= settings.max_level else float(get_xp(id) - start) / maxi(next - start, 1)
	return {"level": level, "share": share, "xp": get_xp(id), "next": next, "is_active": not id.is_empty()}
